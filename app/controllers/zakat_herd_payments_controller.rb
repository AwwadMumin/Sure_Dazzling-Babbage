# Animals given for the year of one herd, all at once or in parts.
class ZakatHerdPaymentsController < ApplicationController
  include ZakatEnabled
  require_zakat_flag :livestock

  before_action :require_intention!, only: :create
  before_action :set_herd

  def new
  end

  def create
    animals = by_animal(:animals).transform_values(&:to_i).select { |_, count| count.positive? }
    details = params.permit(:recipient, :recipient_category, :note).to_h.symbolize_keys

    if params[:give_as] == "value" && animals.any?
      details[:paid_value] = @tracker.value_of(animals, by_animal(:prices))
      return redirect_to(zakat_path(tab: "animals"), alert: t(".no_price")) unless details[:paid_value]
    end

    if @tracker.give!(@year.id, animals, **details)
      redirect_to zakat_path(tab: "animals"), notice: t(".saved")
    else
      redirect_to zakat_path(tab: "animals"), alert: t(".nothing_due")
    end
  rescue ActiveRecord::RecordInvalid => e
    redirect_to zakat_path(tab: "animals"), alert: e.record.errors.full_messages.to_sentence
  end

  private
    def by_animal(key)
      params[key].is_a?(ActionController::Parameters) ? params[key].permit(*@owed.map(&:first)).to_h : {}
    end

    def set_herd
      @tracker = Zakat::HerdTracker.new(Current.user)
      @tracker.refresh!
      @year = Current.user.zakat_herd_years.find(params[:year_id])
      @owed = @tracker.owed_on(@year)
    end
end
