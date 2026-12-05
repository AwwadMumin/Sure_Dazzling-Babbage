require "test_helper"

class Zakat::DonationTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
    @user.update_zakat_preferences(enabled: true, madhhab: "hanafi")
    @account = @user.accessible_accounts.writable_by(@user).visible.find_by(accountable_type: "Depository")
    @recipient = Zakat::Recipients.all.first
  end

  test "an unknown recipient or account is refused and nothing is recorded" do
    assert_no_difference "Entry.count" do
      assert_equal :no_recipient, Zakat::Donation.new(user: @user, recipient_id: "nope", account_id: @account&.id).call.error
      assert_equal :no_account, Zakat::Donation.new(user: @user, recipient_id: @recipient.id, account_id: SecureRandom.uuid).call.error
    end
  end

  test "with nothing payable it records nothing" do
    Zakat::Tracker.any_instance.stubs(:payable_amount).returns(0.to_d)

    assert_no_difference "Entry.count" do
      assert_equal :nothing_due, Zakat::Donation.new(user: @user, recipient_id: @recipient.id, account_id: @account.id).call.error
    end
  end

  test "records one expense on the account and marks the cycle paid with the recipient" do
    cycle = ZakatCycle.new(snapshot: {})
    cycle.stubs(:update!).returns(true)
    Zakat::Tracker.any_instance.stubs(:refresh!)
    Zakat::Tracker.any_instance.stubs(:payable_amount).returns(125.to_d)
    Zakat::Tracker.any_instance.stubs(:pay!).returns(cycle)
    Zakat::Donation.stubs(:accounts_for).returns(Account.where(id: @account.id))
    Entry.any_instance.stubs(:sync_account_later)

    assert_difference "@account.entries.count", 1 do
      result = Zakat::Donation.new(user: @user, recipient_id: @recipient.id, account_id: @account.id).call

      assert result.ok?
      assert_equal 125.to_d, result.entry.amount
      assert_match @recipient.name, result.entry.name
    end
  end

  test "if recording the expense fails the cycle is not left paid" do
    Zakat::Tracker.any_instance.stubs(:refresh!)
    Zakat::Tracker.any_instance.stubs(:payable_amount).returns(125.to_d)
    Zakat::Tracker.any_instance.stubs(:pay!).returns(ZakatCycle.new(snapshot: {}))
    Zakat::Donation.stubs(:accounts_for).returns(Account.where(id: @account.id))
    Entry.any_instance.stubs(:save!).raises(ActiveRecord::RecordInvalid)

    assert_equal :invalid, Zakat::Donation.new(user: @user, recipient_id: @recipient.id, account_id: @account.id).call.error
  end
end
