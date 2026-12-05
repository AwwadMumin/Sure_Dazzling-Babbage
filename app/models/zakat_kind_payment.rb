# Zakat paid in kind: animals for a herd, kilos for a harvest. Money Zakat has
# its own record (ZakatCycle). A herd has a year too (ZakatHerdYear), which can
# be given in several parts. A harvest owes Zakat once, so a crop payment holds
# for the harvest of that account and date.
class ZakatKindPayment < ApplicationRecord
  KINDS = %w[livestock crop].freeze

  belongs_to :user
  belongs_to :account, optional: true
  belongs_to :zakat_herd_year, optional: true

  validates :kind, inclusion: { in: KINDS }
  validates :category, :name, :paid_on, :ends_on, presence: true
  validates :quantity, numericality: { greater_than: 0 }
  validates :recipient_category, inclusion: { in: Zakat::RECIPIENT_CATEGORIES }, allow_blank: true
  validates :recipient, :note, length: { maximum: 200 }
  validates :paid_value, numericality: { greater_than: 0, less_than: 10**14 }, allow_nil: true

  scope :newest_first, -> { order(paid_on: :desc, created_at: :desc) }
  scope :covering, ->(date) { where("paid_on <= ? AND ends_on > ?", date, date) }

  # What was paid, as text-ready pieces: [[animal_key, count]] for a herd,
  # kilos for a crop.
  def animals = due.map { |animal, count| [ animal, count.to_i ] }

  def kilos = due["kg"].to_d
end
