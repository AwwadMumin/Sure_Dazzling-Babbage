class ZakatController < ApplicationController
  before_action :require_zakat_enabled!

  def show
    @calculator = Zakat::Calculator.new(Current.user)
    @tracker = Zakat::Tracker.new(Current.user, calculator: @calculator)
    @tracker.refresh!
    @cycles = @tracker.open_cycles
    @cycle = @tracker.open_cycle
    @due_amount = @tracker.due_amount
    @can_pay = @tracker.payable_cycles.any?
    @payments = Current.user.zakat_cycles.paid.logged.newest_first
    @active_tab = params[:tab].presence_in(%w[overview logs]) || "overview"
    @breadcrumbs = [ [ t("breadcrumbs.home"), root_path ], [ t("breadcrumbs.zakat"), nil ] ]
  end

  # The nisab basis, the year calendar, the debt, interest and crypto choices,
  # and an optional price typed in for each metal.
  def update
    permitted = params.fetch(:zakat, {}).permit(
      :nisab_basis, :gold_nisab_grams, :calendar, :debt_mode, :include_interest, :crypto_status,
      :gold_price_override, :silver_price_override
    )
    Current.user.update_zakat_preferences(permitted.to_h.symbolize_keys)
    redirect_to zakat_path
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

  private
    def require_zakat_enabled!
      redirect_to settings_preferences_path unless Current.user.zakat_enabled?
    end
end
