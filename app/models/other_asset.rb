class OtherAsset < ApplicationRecord
  include Accountable

  validates :zakat_metal_use, inclusion: { in: Zakat::METAL_USES }, allow_blank: true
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
end
