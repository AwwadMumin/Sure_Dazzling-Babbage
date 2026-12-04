require "test_helper"

class Zakat::TrackerTest < ActiveSupport::TestCase
  FakeCalculator = Struct.new(:nisab, :hawl_days, :calendar, :money_rate, :currency, keyword_init: true)

  # Net wealth per day, as the wealth history would report it.
  class FakeHistory
    def initialize(by_date, default)
      @by_date = by_date
      @default = default
    end

    def raw_net(date) = @by_date.fetch(date, @default)
  end

  setup do
    @user = users(:family_admin)
    @user.zakat_cycles.destroy_all
    @today = Date.current
    @calculator = FakeCalculator.new(nisab: 1000.to_d, hawl_days: 10, calendar: "hijri", money_rate: BigDecimal("0.025"), currency: "USD")
  end

  def track(madhhab, wealth_by_offset, default: 0)
    @user.update_zakat_preferences(enabled: true, madhhab: madhhab)
    @user.update_zakat_evaluated_on(@today - 20)
    by_date = wealth_by_offset.transform_keys { |offset| @today + offset }
    Zakat::WealthHistory.stubs(:new).returns(FakeHistory.new(by_date, default.to_d))
    Zakat::Tracker.new(@user.reload, calculator: @calculator).refresh!
    @user.zakat_cycles.order(:started_on)
  end

  test "the year starts the day wealth reaches the nisab" do
    cycles = track("maliki", (-5..0).to_h { |o| [ o, 1500 ] })

    assert_equal 1, cycles.size
    assert_equal @today - 5, cycles.first.started_on
    assert_equal @today + 5, cycles.first.ends_on
    assert_equal "active", cycles.first.status
  end

  test "below the nisab resets the year for non-Hanafi schools and a new one starts later" do
    wealth = { -15 => 5000, -14 => 5000, -13 => 5000, -12 => 0, -11 => 0, -3 => 2000, -2 => 2000, -1 => 2000, 0 => 2000 }
    cycles = track("maliki", wealth)

    assert_equal %w[broken active], cycles.map(&:status)
    assert_equal @today - 3, cycles.last.started_on
  end

  test "Hanafi keeps the year running through a dip and it falls due at the end if above the nisab" do
    wealth = (-15..-11).to_h { |o| [ o, 5000 ] }.merge((-10..-6).to_h { |o| [ o, 100 ] }).merge(-5 => 3000)
    cycles = track("hanafi", wealth, default: 100)

    assert_equal 1, cycles.size
    assert_equal "due", cycles.first.status
    assert_equal 3000, cycles.first.matured_net
  end

  test "Hanafi year lapses when it ends below the nisab" do
    wealth = (-15..-6).to_h { |o| [ o, 5000 ] }
    cycles = track("hanafi", wealth, default: 100)

    assert_equal %w[lapsed], cycles.map(&:status)
  end

  test "paying early records the payment and leaves the money out until the year would have ended" do
    track("maliki", (-5..0).to_h { |o| [ o, 4000 ] })
    @calculator.define_singleton_method(:net_wealth) { 4000.to_d }
    @calculator.define_singleton_method(:total_wealth) { 4000.to_d }
    @calculator.define_singleton_method(:debts) { 0.to_d }
    @calculator.define_singleton_method(:wealth_lines) { [] }
    @calculator.define_singleton_method(:exclusions) { [] }
    @calculator.define_singleton_method(:herds) { [] }
    @calculator.define_singleton_method(:harvests) { [] }

    paid = Zakat::Tracker.new(@user.reload, calculator: @calculator).pay!

    assert paid.paid?
    assert_equal 100, paid.paid_amount
    assert_equal 4000, paid.paid_net
    assert paid.excluding?(@today)
    assert_not paid.excluding?(paid.ends_on)
  end
end
