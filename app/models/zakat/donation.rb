# Pays the Zakat owed now to one of the Zakat::Recipients from one of the user's accounts: records the
# money as an expense on that account and marks the cycles as paid, together or not at all.
#
# This records the payment. It does not move money to the organisation: the user still sends the
# money (the recipient's website, when it has one, is shown for that).
class Zakat::Donation
  # A plain error, not ActiveRecord::Rollback: the transaction block would swallow that one silently.
  Halt = Class.new(StandardError)

  Result = Data.define(:ok, :error, :entry, :amount) do
    def ok? = ok
  end

  def initialize(user:, recipient_id:, account_id:)
    @user = user
    @recipient = Zakat::Recipients.find(recipient_id)
    @account = Zakat::Donation.accounts_for(user).find_by(id: account_id)
  end

  # Accounts money can be paid from: writable, open, in the currency Zakat is worked out in.
  def self.accounts_for(user, currency = Zakat::Calculator.new(user).currency)
    user.accessible_accounts.writable_by(user).visible.where(accountable_type: "Depository", currency: currency)
  end

  def call
    return failure(:no_recipient) unless @recipient
    return failure(:no_account) unless @account

    entry = nil
    amount = nil
    Account.transaction do
      tracker = Zakat::Tracker.new(@user)
      tracker.refresh!
      amount = tracker.payable_remaining
      raise Halt, :nothing_due unless amount.positive?

      cycle = tracker.pay!(recipient: @recipient.name)
      raise Halt, :nothing_due unless cycle

      entry = @account.entries.new(
        name: "Zakat: #{@recipient.name}", date: Date.current, amount: amount, currency: @account.currency,
        notes: "Zakat paid to #{@recipient.name}", entryable_type: "Transaction", entryable_attributes: { category_id: category.id }
      )
      entry.save!
      cycle.update!(snapshot: (cycle.snapshot || {}).merge("recipient" => { "id" => @recipient.id, "name" => @recipient.name },
                                                    "entry_id" => entry.id))
    end

    entry.sync_account_later
    Result.new(ok: true, error: nil, entry: entry, amount: amount)
  rescue Halt => e
    failure(e.message.to_sym)
  rescue ActiveRecord::RecordInvalid
    failure(:invalid)
  end

  private

    # Its own category, so the cash flow and budgets show Zakat as a line of its own.
    def category
      family = @user.family
      family.categories.find_by(name: I18n.t("zakat.category_name")) ||
        family.categories.create!(name: I18n.t("zakat.category_name"), color: "#4da568", lucide_icon: "hand-heart")
    end

    def failure(error) = Result.new(ok: false, error: error, entry: nil, amount: nil)
end
