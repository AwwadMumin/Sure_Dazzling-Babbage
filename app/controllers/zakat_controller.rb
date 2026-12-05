class ZakatController < ApplicationController
  before_action :require_zakat_enabled!

  def show
    @calculator = Zakat::Calculator.new(Current.user)
    @tracker = Zakat::Tracker.new(Current.user, calculator: @calculator)
    @tracker.refresh!
    warn_of_removed_years
    @insights = Zakat::Insights.new(@calculator)
    @cycles = @tracker.open_cycles
    @cycle = @tracker.open_cycle
    @due_amount = @tracker.due_amount
    @due_years = @cycles.select(&:due?).map { |c| [ c, @tracker.amount_due(c) ] }
    @expected_amount = @tracker.expected_amount
    @payable_amount = @tracker.payable_amount
    @can_pay = @tracker.payable_cycles.any?
    @payments = Current.user.zakat_cycles.paid.logged.newest_first
    @kind_payments = Current.user.zakat_kind_payments.newest_first
    @active_tab = params[:tab].presence_in(%w[overview logs]) || "overview"
    @breadcrumbs = [ [ t("breadcrumbs.home"), root_path ], [ t("breadcrumbs.zakat"), nil ] ]
  end

  # The nisab basis, the year calendar, the debt, interest and crypto choices,
  # and an optional price typed in for each metal.
  def update
    submitted = params[:zakat]
    submitted = ActionController::Parameters.new unless submitted.is_a?(ActionController::Parameters)
    permitted = submitted.permit(
      :nisab_basis, :gold_nisab_grams, :calendar, :debt_mode, :include_interest, :crypto_status,
      :gold_price_override, :silver_price_override
    ).to_h.symbolize_keys
    invalid = permitted.slice(:gold_price_override, :silver_price_override).reject { |_, value| valid_price?(value) }
    Current.user.update_zakat_preferences(permitted.except(*invalid.keys))
    redirect_to zakat_path, alert: (t(".invalid_price") if invalid.any?)
  end

  # Marks the Zakat on the cycles that can be paid now as paid.
  def pay
    tracker = Zakat::Tracker.new(Current.user)
    tracker.refresh!
    if tracker.pay!
      redirect_to zakat_path(tab: "logs"), notice: t(".paid")
    else
      redirect_to zakat_path, alert: t(".nothing_due")
    end
  end

  # The "Pay Zakat" dialog: pick an organisation and the account to pay from.
  def donation
    calculator = Zakat::Calculator.new(Current.user)
    tracker = Zakat::Tracker.new(Current.user, calculator: calculator)
    tracker.refresh!
    @amount = tracker.payable_amount
    @currency = calculator.currency
    @recipients = Zakat::Recipients.all
    @accounts = Zakat::Donation.accounts_for(Current.user, @currency).order(:name)
    return redirect_to zakat_path, alert: t("zakat.pay.nothing_due") unless @amount.positive?
  end

  # Records the Zakat as paid to the chosen organisation, from the chosen account.
  def donate
    result = Zakat::Donation.new(
      user: Current.user, recipient_id: params[:recipient_id], account_id: params[:account_id]
    ).call

    if result.ok?
      redirect_to zakat_path(tab: "logs"), notice: t(".paid", name: Zakat::Recipients.find(params[:recipient_id]).name)
    else
      redirect_to zakat_path, alert: t(".#{result.error}")
    end
  end

  # Marks the animals of one herd, or one harvest's crop, as paid.
  def pay_kind
    key = params[:kind] == "crop" ? params[:account_id].to_s : params[:category].to_s
    if Zakat::Calculator.new(Current.user).pay_in_kind!(params[:kind].to_s, key)
      redirect_to zakat_path(tab: "logs"), notice: t(".paid")
    else
      redirect_to zakat_path, alert: t(".nothing_due")
    end
  end

  private
    # The background refresh of the figures replaces only its own frame, so a
    # message sent with it would be lost: it waits for a full page.
    def warn_of_removed_years
      return if turbo_frame_request?

      dates = Current.user.take_zakat_removed_years
      return if dates.empty?

      flash.now[:alert] = t(".years_removed", count: dates.size, dates: dates.map { |date| helpers.format_date(date) }.to_sentence)
    end

    # Empty goes back to the live price. Anything else must be a plain positive
    # number: "1,5" would otherwise be saved as 1.
    def valid_price?(value)
      value.blank? || (value.to_s.match?(/\A\s*\d+(\.\d+)?\s*\z/) && value.to_d.positive? && value.to_d <= Zakat::MAX_METAL_PRICE)
    end

    def require_zakat_enabled!
      redirect_to settings_preferences_path unless Current.user.zakat_enabled?
    end
end
