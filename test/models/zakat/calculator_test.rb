require "test_helper"

class Zakat::CalculatorTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
    @family = @user.family
    @family.accounts.destroy_all
    @user.zakat_cycles.destroy_all
    @user.update_zakat_preferences(enabled: true, madhhab: "hanbali", nisab_basis: "silver", silver_price_override: "1")
  end

  test "wealth exactly at the nisab reaches it" do
    cash(595)
    assert_equal 595, calc.nisab
    assert calc.nisab_reached?
    assert_equal BigDecimal("14.87"), calc.money_due
  end

  test "wealth one cent below the nisab does not" do
    cash(BigDecimal("594.99"))
    assert_not calc.nisab_reached?
    assert_equal 0, calc.money_due
  end

  test "the Gregorian calendar uses its own year and rate" do
    @user.update_zakat_preferences(calendar: "gregorian")
    cash(10_000)
    assert_equal 365, calc.hawl_days
    assert_equal BigDecimal("257.7"), calc.money_due
  end

  test "debts come off the wealth" do
    cash(1_000)
    debt(500)
    assert_equal 500, calc.net_wealth
    assert_not calc.nisab_reached?
  end

  test "debts larger than the wealth leave zero, not a negative" do
    cash(1_000)
    debt(5_000)
    assert_equal 0, calc.net_wealth
    assert_equal 0, calc.money_due
  end

  test "money already paid on is left out until its year ends" do
    cash(10_000)
    cycle = @user.zakat_cycles.create!(started_on: Date.current - 10, ends_on: Date.current + 10, calendar: "hijri",
                                       status: "paid", paid_on: Date.current, paid_net: 4_000)
    assert_equal 6_000, calc.net_wealth

    cycle.update!(ends_on: Date.current)
    assert_equal 10_000, calc.net_wealth
  end

  test "without a metal price there is no nisab and nothing is due" do
    Zakat::MetalPrice.stubs(:per_gram).returns(nil)
    @user.update_zakat_preferences(silver_price_override: "")
    cash(10_000)
    assert_nil calc.nisab
    assert_equal 0, calc.money_due
  end

  test "the Shafi'i school does not take debts off" do
    @user.update_zakat_preferences(madhhab: "shafii")
    cash(1_000)
    debt(500)
    assert_equal 1_000, calc.net_wealth
  end

  test "only accounts the user owns count, not ones shared with them" do
    cash(1_000)
    shared = @family.accounts.create!(name: "Theirs", balance: 50_000, currency: @family.currency, accountable: Depository.new,
                                      owner: users(:family_member))
    shared.account_shares.find_or_create_by!(user: @user) { |share| share.permission = "full_control" }
    assert_equal 1_000, calc.net_wealth
  end

  test "gold and silver savings count in every school" do
    metal("gold", 3_000)
    metal("silver", 700)
    Zakat::MADHHABS.each do |madhhab|
      @user.update_zakat_preferences(madhhab: madhhab)
      assert_equal 3_700, calc.net_wealth, madhhab
    end
  end

  test "worn jewellery counts only in the Hanafi school" do
    metal("jewellery", 3_000)
    { "hanafi" => 3_000, "maliki" => 0, "shafii" => 0, "hanbali" => 0 }.each do |madhhab, expected|
      @user.update_zakat_preferences(madhhab: madhhab)
      assert_equal expected, calc.net_wealth, madhhab
    end
  end

  test "a currency with no exchange rate is reported" do
    cash(1_000)
    @family.accounts.create!(name: "Abroad", balance: 500, currency: "KWD", accountable: Depository.new, owner: @user)
    assert_equal [ "KWD" ], calc.unconverted_currencies
    assert_equal 1_000, calc.net_wealth
  end

  test "Shafi'i does not add gold to silver, the Hanafi school does" do
    combining_setup
    metal("gold", 5_000)
    metal("silver", 1_500)
    { "shafii" => 1_500, "hanafi" => 6_500 }.each do |madhhab, expected|
      @user.update_zakat_preferences(madhhab: madhhab)
      assert_equal expected, calc.net_wealth, madhhab
    end
  end

  test "Maliki and Hanbali add gold and silver as parts of their nisabs" do
    combining_setup
    gold = metal("gold", 4_250)
    metal("silver", 595)
    %w[maliki hanbali].each do |madhhab|
      @user.update_zakat_preferences(madhhab: madhhab)
      assert_equal 4_845, calc.net_wealth, "#{madhhab}: half and half"

      gold.update!(balance: 3_825)
      assert_equal 0, calc.net_wealth, "#{madhhab}: 0.45 and half"
      gold.update!(balance: 4_250)
    end
  end

  test "money helps gold reach the nisab" do
    combining_setup
    metal("gold", 5_000)
    cash(600)
    %w[shafii maliki hanbali].each do |madhhab|
      @user.update_zakat_preferences(madhhab: madhhab)
      assert_equal 5_600, calc.net_wealth, madhhab
    end
  end

  test "herds of one kind in several accounts are judged together" do
    2.times do |i|
      @family.accounts.create!(name: "Flock #{i}", balance: 0, currency: @family.currency, owner: @user,
                               accountable: OtherAsset.new(zakat_category: "sheep", zakat_quantity: 25))
    end
    herd = calc.herds.sole
    assert_equal 50, herd.count
    assert_equal [ [ "sheep", 1 ] ], herd.due
  end

  private
    # Gold nisab 8,500 and silver nisab 1,190.
    def combining_setup
      @user.update_zakat_preferences(nisab_basis: "lowest", gold_price_override: "100", silver_price_override: "2")
    end

    def metal(category, amount)
      @family.accounts.create!(name: category, balance: amount, currency: @family.currency,
                               accountable: OtherAsset.new(zakat_category: category), owner: @user)
    end

    def calc = Zakat::Calculator.new(@user.reload)

    def cash(amount)
      @family.accounts.create!(name: "Cash", balance: amount, currency: @family.currency, accountable: Depository.new, owner: @user)
    end

    def debt(amount)
      @family.accounts.create!(name: "Debt", balance: amount, currency: @family.currency, accountable: OtherLiability.new, owner: @user)
    end
end
