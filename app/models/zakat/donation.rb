# Pays the Zakat owed now to a recipient the user names, from one of the user's accounts: records
# the money as an expense on that account and marks the cycles as paid, together or not at all.
#
# This records the payment. It does not transfer money: the user still sends it.
class Zakat::Donation
  # A plain error, not ActiveRecord::Rollback: the transaction block would swallow that one silently.
  Halt = Class.new(StandardError)

  Result = Data.define(:ok, :error, :entry, :amount) do
    def ok? = ok
  end

  def initialize(user:, recipient:, account_id:, note: nil)
    @user = user
    @recipient = recipient.to_s.strip.first(200)
    @note = note.to_s.strip.first(200).presence
    @account = Zakat::Donation.accounts_for(user).find_by(id: account_id)
  end

  # Accounts money can be paid from: writable, open, in the currency Zakat is worked out in.
  def self.accounts_for(user, currency = Zakat::Calculator.new(user).currency)
    user.accessible_accounts.writable_by(user).visible.where(accountable_type: "Depository", currency: currency)
  end

  def call
    return failure(:no_recipient) if @recipient.blank?
    return failure(:no_account) unless @account

    entry = nil
    amount = nil
    Account.transaction do
      tracker = Zakat::Tracker.new(@user)
      tracker.refresh!
      amount = tracker.payable_remaining
      raise Halt, :nothing_due unless amount.positive?

      cycle = tracker.pay!(recipient: @recipient)
      raise Halt, :nothing_due unless cycle

      entry = @account.entries.new(
        name: "Zakat: #{@recipient}", date: Date.current, amount: amount, currency: @account.currency,
        notes: [ "Zakat paid to #{@recipient}", @note ].compact.join(". "), entryable_type: "Transaction", entryable_attributes: { category_id: category.id }
      )
      entry.save!
      cycle.update!(snapshot: (cycle.snapshot || {}).merge("recipient" => { "name" => @recipient }, "note" => @note, "entry_id" => entry.id))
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
