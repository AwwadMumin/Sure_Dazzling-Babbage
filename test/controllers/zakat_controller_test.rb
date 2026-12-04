require "test_helper"

class ZakatControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in @user = users(:family_admin)
    @family = @user.family
    @family.accounts.destroy_all
    @user.zakat_cycles.destroy_all
    @user.update_zakat_preferences(enabled: true, madhhab: "shafii", nisab_basis: "silver", silver_price_override: "1")
  end

  test "redirects to preferences when Zakat is off" do
    @user.update_zakat_preferences(enabled: false)
    get zakat_path
    assert_redirected_to settings_preferences_path
  end

  test "no year starts below the nisab" do
    get zakat_path
    assert_response :success
    assert_empty @user.zakat_cycles
  end

  test "reaching the nisab starts a year" do
    cash(10_000)
    get zakat_path
    assert_response :success
    assert_equal %w[active], @user.zakat_cycles.pluck(:status)
  end

  test "paying closes the year and records the amount" do
    cash(10_000)
    get zakat_path
    post pay_zakat_path
    assert_redirected_to zakat_path(tab: "logs")
    paid = @user.zakat_cycles.paid.sole
    assert_equal 10_000, paid.paid_net
    assert_equal 250, paid.paid_amount
  end

  test "there is nothing to pay below the nisab" do
    post pay_zakat_path
    assert_redirected_to zakat_path
    assert_empty @user.zakat_cycles
  end

  test "saves the nisab basis and calendar" do
    patch zakat_path, params: { zakat: { nisab_basis: "gold", calendar: "gregorian" } }
    assert_redirected_to zakat_path
    assert_equal "gold", @user.reload.zakat_nisab_basis
    assert_equal "gregorian", @user.zakat_calendar
  end

  test "warns when a currency has no exchange rate" do
    @family.accounts.create!(name: "Abroad", balance: 500, currency: "KWD", accountable: Depository.new, owner: @user)
    get zakat_path
    assert_response :success
    assert_match "No exchange rate for KWD", response.body
  end

  private
    def cash(amount)
      @family.accounts.create!(name: "Cash", balance: amount, currency: @family.currency, accountable: Depository.new, owner: @user)
    end
end
