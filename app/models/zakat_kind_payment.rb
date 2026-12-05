# Zakat paid in kind: animals for a herd, kilos for a harvest. Money Zakat has
# its own record (ZakatCycle); these have no cycle, only the year that the
# payment covers, so the same herd or harvest is not asked for twice.
#
# A payment holds only while what it was paid on is unchanged: a different
# number of animals, or a different harvest, is owed again.
class ZakatKindPayment < ApplicationRecord
  KINDS = %w[livestock crop].freeze

  belongs_to :user
  belongs_to :account, optional: true

  validates :kind, inclusion: { in: KINDS }
  validates :category, :name, :paid_on, :ends_on, presence: true
  validates :quantity, numericality: { greater_than: 0 }

  scope :newest_first, -> { order(paid_on: :desc, created_at: :desc) }
  scope :covering, ->(date) { where("paid_on <= ? AND ends_on > ?", date, date) }

  # What was paid, as text-ready pieces: [[animal_key, count]] for a herd,
  # kilos for a crop.
  def animals = due.map { |animal, count| [ animal, count.to_i ] }

  def kilos = due["kg"].to_d
end
