require "test_helper"

class Zakat::OtherAssetFieldsTest < ActiveSupport::TestCase
  test "rejects negative and fractional herds and negative harvests" do
    assert_not asset("camels", -5).valid?
    assert_not asset("sheep", 39.9).valid?
    assert_not asset("crops", -10, "rain").valid?
  end

  test "crops need a known irrigation method" do
    assert_not asset("crops", 1000).valid?
    assert_not asset("crops", 1000.5, "mixed").valid?, "the harvest date is required"
    dated = asset("crops", 1000.5, "mixed")
    dated.zakat_harvested_on = Date.current
    assert dated.valid?
  end

  test "accepts whole herds and assets with no Zakat type" do
    assert_not asset("cows", 30).valid?, "how the animals are fed is required"
    herd = asset("cows", 30)
    herd.zakat_grazing_status = "grazing"
    assert herd.valid?
    assert OtherAsset.new.valid?
  end

  test "an invalid herd stops the account from saving" do
    user = users(:family_admin)
    account = user.family.accounts.new(name: "Herd", balance: 0, currency: "USD", owner: user, accountable: asset("camels", -5))
    assert_not account.save
  end

  test "an unknown Zakat category is rejected" do
    assert_not OtherAsset.new(zakat_category: "banana").valid?
    assert OtherAsset.new(zakat_category: "gold").valid?
    assert OtherAsset.new(zakat_category: "").valid?
  end

  test "a negative rental income is rejected" do
    [ Vehicle, Property ].each do |type|
      record = type.new(zakat_purpose: "rental", zakat_rental_income: -1)
      assert_not record.valid?, type.name
      assert record.errors[:zakat_rental_income].any?, type.name

      record.zakat_rental_income = 0
      record.valid?
      assert_empty record.errors[:zakat_rental_income], type.name
    end
  end

  test "a quantity that is not a number is refused, also over a zero" do
    asset = OtherAsset.new(zakat_category: "sheep", zakat_grazing_status: "grazing", zakat_quantity: "abc")
    assert_not asset.valid?
    assert asset.errors.of_kind?(:zakat_quantity, :not_a_number)

    asset = OtherAsset.create!(zakat_category: "sheep", zakat_grazing_status: "grazing", zakat_quantity: 0)
    asset.zakat_quantity = "abc"
    assert_not asset.valid?
  end

  private
    def asset(category, quantity, irrigation = nil)
      OtherAsset.new(zakat_category: category, zakat_quantity: quantity, zakat_irrigation: irrigation)
    end
end
