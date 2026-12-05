require "test_helper"

class Zakat::RulesTest < ActiveSupport::TestCase
  setup { @rules = Zakat::Rules.for("hanafi") }

  test "v5 vector 28: wheat" do
    rules = Zakat::Rules.for("shafii")
    assert_equal 100, rules.crop_due_kg(1_000, "rain")
    assert_equal 50, rules.crop_due_kg(1_000, "paid")
    assert_equal 0, rules.crop_due_kg(600, "rain")
    assert_equal 70, rules.crop_due_kg(700, "rain")
    assert_equal 63, rules.crop_due_kg(630, "rain")
    assert rules.crop_disputed?(630)

    assert_equal 60, Zakat::Rules.for("hanafi").crop_due_kg(600, "rain"), "Abu Hanifa has no nisab"
  end

  test "v5 vector 29: debt on a crop" do
    %w[maliki shafii].each do |school|
      assert_equal :none, Zakat::Rules.for(school).crop_debt_deduction
      assert_equal 100, Zakat::Rules.for(school).crop_due_kg(1_000, "rain")
    end
    %w[hanafi hanbali].each { |school| assert_equal :needs_scholar, Zakat::Rules.for(school).crop_debt_deduction }
  end

  test "200 and 400 camels can be paid in more than one way" do
    rules = Zakat::Rules.for("hanafi")
    assert_equal [ [ [ "hiqqa", 4 ] ], [ [ "bint_labun", 5 ] ] ], rules.livestock_options("camels", 200)
    assert_equal [ [ [ "hiqqa", 8 ] ], [ [ "bint_labun", 10 ] ], [ [ "bint_labun", 5 ], [ "hiqqa", 4 ] ] ], rules.livestock_options("camels", 400)
    assert_equal 1, rules.livestock_options("camels", 130).size
    assert_equal 2, rules.livestock_options("cows", 120).size
  end

  test "crops owe nothing below the threshold" do
    rules = Zakat::Rules.for("shafii")
    assert_equal 0, rules.crop_due_kg(611, "rain")
  end

  test "crops owe the irrigation rate on the whole harvest from the threshold" do
    rules = Zakat::Rules.for("shafii")
    assert_equal 100, rules.crop_due_kg(1000, "rain")
    assert_equal 75, rules.crop_due_kg(1000, "mixed")
    assert_equal 50, rules.crop_due_kg(1000, "paid")
    assert_equal 63, rules.crop_due_kg(630, "rain")
    assert rules.crop_disputed?(630)
    assert_not rules.crop_disputed?(744)
    assert_not rules.crop_disputed?(600)
  end

  test "herds owe nothing below their threshold" do
    assert_empty @rules.livestock_due("camels", 4)
    assert_empty @rules.livestock_due("cows", 29)
    assert_empty @rules.livestock_due("sheep", 39)
  end

  test "camel dues" do
    assert_equal [ [ "sheep", 1 ] ], @rules.livestock_due("camels", 5)
    assert_equal [ [ "bint_makhad", 1 ] ], @rules.livestock_due("camels", 30)
    assert_equal [ [ "bint_labun", 2 ], [ "hiqqa", 1 ] ], @rules.livestock_due("camels", 130)
  end

  test "cow dues" do
    assert_equal [ [ "tabi", 1 ] ], @rules.livestock_due("cows", 30)
    assert_equal [ [ "musinna", 1 ] ], @rules.livestock_due("cows", 40)
    assert_equal [ [ "tabi", 1 ], [ "musinna", 1 ] ], @rules.livestock_due("cows", 70)
  end

  test "sheep dues" do
    assert_equal [ [ "sheep", 1 ] ], @rules.livestock_due("sheep", 40)
    assert_equal [ [ "sheep", 2 ] ], @rules.livestock_due("sheep", 121)
    assert_equal [ [ "sheep", 3 ] ], @rules.livestock_due("sheep", 201)
    assert_equal [ [ "sheep", 4 ] ], @rules.livestock_due("sheep", 400)
  end

  test "the Hanafi nisab uses its own weights and the others 85 g and 595 g" do
    assert_equal BigDecimal("87.48"), Zakat::Rules.for("hanafi").nisab_grams("gold")
    assert_equal BigDecimal("612.36"), Zakat::Rules.for("hanafi").nisab_grams("silver")
    %w[maliki shafii hanbali].each do |madhhab|
      assert_equal 85, Zakat::Rules.for(madhhab).nisab_grams("gold")
      assert_equal 595, Zakat::Rules.for(madhhab).nisab_grams("silver")
    end
  end

  test "the 92 g gold option applies outside the Hanafi school" do
    assert_equal 92, Zakat::Rules.for("shafii").nisab_grams("gold", gold_grams: 92)
    assert_equal BigDecimal("87.48"), Zakat::Rules.for("hanafi").nisab_grams("gold", gold_grams: 92)
  end

  test "worn jewelry counts only in the Hanafi school" do
    assert Zakat::Rules.for("hanafi").worn_jewelry_counts?
    %w[maliki shafii hanbali].each { |m| assert_not Zakat::Rules.for(m).worn_jewelry_counts? }
  end

  test "Hanafi money owed by an acknowledging debtor is counted at collection, by grade" do
    hanafi = Zakat::Rules.for("hanafi")

    assert_equal :at_collection, hanafi.receivable("solvent_acknowledged", "loan").mode
    assert_equal :at_collection, hanafi.receivable("insolvent_acknowledged", "trade_sale").mode
    assert_equal :needs_scholar, hanafi.receivable("solvent_acknowledged", "non_trade_sale").mode
    assert_equal :none, hanafi.receivable("solvent_acknowledged", "dowry_khul_diya").mode
    assert_equal :none, hanafi.receivable("denied_no_proof", "loan").mode
    assert_equal :needs_scholar, hanafi.receivable("denied_with_proof", "loan").mode
  end

  test "Maliki counts a debt for one year at collection" do
    receivable = Zakat::Rules.for("maliki").receivable("insolvent_acknowledged", "loan")

    assert_equal :at_collection, receivable.mode
    assert_equal :one, receivable.years
  end

  test "Shafi'i counts a debt that is due now every year, and a deferred one at collection" do
    shafii = Zakat::Rules.for("shafii")

    assert_equal :yearly, shafii.receivable("solvent_acknowledged", "loan").mode
    assert_equal :at_collection, shafii.receivable("solvent_acknowledged", "loan", deferred: true).mode
    assert_equal :at_collection, shafii.receivable("insolvent_acknowledged", "loan").mode
  end

  test "Hanbali counts a debt for the past years at collection and leaves a denied one to a scholar" do
    hanbali = Zakat::Rules.for("hanbali")

    assert_equal :all, hanbali.receivable("solvent_acknowledged", "loan").years
    assert_equal :needs_scholar, hanbali.receivable("denied_no_proof", "loan").mode
  end

  test "a gift or inheritance not yet received owes nothing" do
    %w[hanafi maliki shafii hanbali].each do |madhhab|
      assert_equal :none, Zakat::Rules.for(madhhab).receivable("solvent_acknowledged", "gift_or_inheritance").mode
    end
  end

  test "amounts are rounded down to the currency unit" do
    assert_equal BigDecimal("12.24"), Zakat.round_down(BigDecimal("12.2472"), "USD")
    assert_equal 12, Zakat.round_down(BigDecimal("12.9"), "JPY")
  end
end
