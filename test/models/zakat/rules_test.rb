require "test_helper"

class Zakat::RulesTest < ActiveSupport::TestCase
  setup { @rules = Zakat::Rules.for("hanafi") }

  test "crops owe nothing below the threshold" do
    assert_equal 0, @rules.crop_due_kg(649, "rain")
  end

  test "crops owe the irrigation rate on the whole harvest from the threshold" do
    assert_equal 100, @rules.crop_due_kg(1000, "rain")
    assert_equal 75, @rules.crop_due_kg(1000, "mixed")
    assert_equal 50, @rules.crop_due_kg(1000, "paid")
    assert_equal 65, @rules.crop_due_kg(650, "rain")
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
end
