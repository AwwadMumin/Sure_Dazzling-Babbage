class OtherAsset < ApplicationRecord
  include Accountable

  # Only when the Zakat fields change, so older records still save.
  validate :zakat_fields_make_sense, if: -> { zakat_category_changed? || zakat_quantity_changed? || zakat_irrigation_changed? || zakat_harvested_on_changed? || unreadable_quantity? }
  validates :zakat_category, inclusion: { in: Zakat::OTHER_ASSET_CATEGORIES }, allow_blank: true, if: :zakat_category_changed?
  validates :zakat_metal_use, inclusion: { in: Zakat::METAL_USES }, allow_blank: true
  validates :zakat_held_since, comparison: { less_than_or_equal_to: -> { Date.current } }, allow_nil: true
  validates :zakat_harvested_on, comparison: { less_than_or_equal_to: -> { Date.current } }, allow_nil: true
  validates :zakat_karat, inclusion: { in: Zakat::KARATS }, allow_nil: true
  validates :zakat_debtor_status, inclusion: { in: Zakat::DEBTOR_STATUSES }, allow_blank: true
  validates :zakat_debt_origin, inclusion: { in: Zakat::DEBT_ORIGINS }, allow_blank: true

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
      errors.add(:zakat_harvested_on, :blank) if zakat_category == "crops" && zakat_harvested_on.blank?
    end
end
