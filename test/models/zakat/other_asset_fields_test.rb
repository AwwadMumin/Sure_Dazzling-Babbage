require "test_helper"

class Zakat::OtherAssetFieldsTest < ActiveSupport::TestCase
  test "rejects negative and fractional herds and negative harvests" do
    assert_not asset("camels", -5).valid?
    assert_not asset("sheep", 39.9).valid?
    assert_not asset("crops", -10, "rain").valid?
  end

  test "crops need a known irrigation method" do
    assert_not asset("crops", 1000).valid?
    assert asset("crops", 1000.5, "mixed").valid?
  end

  test "accepts whole herds and assets with no Zakat type" do
    assert asset("cows", 30).valid?
    assert OtherAsset.new.valid?
  end

  test "an invalid herd stops the account from saving" do
    user = users(:family_admin)
    account = user.family.accounts.new(name: "Herd", balance: 0, currency: "USD", owner: user, accountable: asset("camels", -5))
    assert_not account.save
  end

  private
    def asset(category, quantity, irrigation = nil)
      OtherAsset.new(zakat_category: category, zakat_quantity: quantity, zakat_irrigation: irrigation)
    end
end
