class OtherAsset < ApplicationRecord
  include Accountable

  # Only when the Zakat fields change, so older records still save.
  validate :zakat_fields_make_sense, if: -> { zakat_category_changed? || zakat_quantity_changed? || zakat_irrigation_changed? || zakat_harvested_on_changed? || zakat_grazing_status_changed? || unreadable_quantity? }
  validates :zakat_category, inclusion: { in: Zakat::OTHER_ASSET_CATEGORIES }, allow_blank: true, if: :zakat_category_changed?
  validates :zakat_metal_use, inclusion: { in: Zakat::METAL_USES }, allow_blank: true
  validates :zakat_held_since, comparison: { less_than_or_equal_to: -> { Date.current } }, allow_nil: true
  validates :zakat_harvested_on, comparison: { less_than_or_equal_to: -> { Date.current } }, allow_nil: true
  validates :zakat_grazing_status, inclusion: { in: Zakat::GRAZING_STATUSES }, allow_nil: true
  validates :zakat_karat, inclusion: { in: Zakat::KARATS }, allow_nil: true
  validates :zakat_debtor_status, inclusion: { in: Zakat::DEBTOR_STATUSES }, allow_blank: true
  validates :zakat_debt_origin, inclusion: { in: Zakat::DEBT_ORIGINS }, allow_blank: true

  after_save :record_head_count, if: -> { livestock? && (saved_change_to_zakat_quantity? || saved_change_to_zakat_grazing_status? || saved_change_to_zakat_category?) }

  def livestock? = Zakat::LIVESTOCK_CATEGORIES.include?(zakat_category)

  # Keeps the herd's history: what it held from today on. The first time, what
  # it held before is written from the day it was held since. A new entry has
  # no account yet; it is read from its own fields until it changes.
  def record_head_count(count = zakat_quantity.to_i)
    owner_id = account&.owner_id
    return unless owner_id && livestock?

    today = Time.use_zone(account.family.resolved_time_zone) { Date.current }
    row = { user_id: owner_id, other_asset_id: id, category: zakat_category }
    unless previously_new_record? || ZakatHeadCount.exists?(other_asset_id: id)
      since = zakat_held_since_before_last_save || zakat_held_since || created_at.to_date
      if since < today
        ZakatHeadCount.record(**row, grazing_status: zakat_grazing_status_before_last_save, counted_on: since,
                                     count: zakat_quantity_before_last_save.to_i)
      end
    end
    ZakatHeadCount.record(**row, grazing_status: zakat_grazing_status, counted_on: today, count: count)
  end

  class << self
    def color
      "#12B76A"
    end

    def icon
      "plus"
    end

    def classification
      "asset"
    end
  end

  private
    # Text such as "abc" would otherwise be saved as 0.
    def unreadable_quantity?
      typed = zakat_quantity_before_type_cast
      typed.is_a?(String) && typed.present? && Float(typed, exception: false).nil?
    end

    def zakat_fields_make_sense
      if unreadable_quantity?
        errors.add(:zakat_quantity, :not_a_number)
      elsif zakat_quantity&.negative?
        errors.add(:zakat_quantity, :greater_than_or_equal_to, count: 0)
      elsif Zakat::LIVESTOCK_CATEGORIES.include?(zakat_category) && zakat_quantity && zakat_quantity.frac != 0
        errors.add(:zakat_quantity, :not_an_integer)
      end

      errors.add(:zakat_irrigation, :inclusion) if zakat_category == "crops" && !Zakat::IRRIGATIONS.include?(zakat_irrigation)
      errors.add(:zakat_grazing_status, :blank) if Zakat::LIVESTOCK_CATEGORIES.include?(zakat_category) && zakat_grazing_status.blank?
      errors.add(:zakat_harvested_on, :blank) if zakat_category == "crops" && zakat_harvested_on.blank?
    end
end
