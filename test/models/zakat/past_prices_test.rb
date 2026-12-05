require "test_helper"

class Zakat::PastPricesTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
    @user.update_zakat_preferences(enabled: true, madhhab: "hanafi")
    Zakat::MetalPrice.stubs(:per_gram).returns(100.to_d)
  end

  test "a past day uses its own price, else the nearest earlier one, else today's" do
    currency = @user.family.currency
    ZakatMetalPrice.store("gold", 50, currency, date: Date.current - 10)
    ZakatMetalPrice.store("gold", 70, currency, date: Date.current - 5)
    calc = Zakat::Calculator.new(@user)
    price = ->(date) { calc.on_prices_of(date) { calc.metal_price_per_gram("gold") } }

    assert_equal 50, price.(Date.current - 10)
    assert_equal 50, price.(Date.current - 7)
    assert_equal 70, price.(Date.current - 1)
    assert_equal 100, price.(Date.current - 20)
    assert_equal 100, price.(Date.current)

    assert calc.price_estimated?("gold", Date.current - 20)
    assert_not calc.price_estimated?("gold", Date.current - 7)
  end

  test "storing a day twice keeps the latest price" do
    2.times { |i| ZakatMetalPrice.store("silver", i + 1, "USD") }
    assert_equal [ 2 ], ZakatMetalPrice.where(metal: "silver").pluck(:price)
  end
end
