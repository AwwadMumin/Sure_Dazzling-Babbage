# The year of one kind of animal, from the day the herd reached its nisab:
# `active` while it runs, `due` once complete with animals still to give, then
# `paid`; `broken` or `lapsed` when the herd fell below the nisab. Kept by
# Zakat::HerdTracker.
#
# `due` holds what the herd owed when the year ended and `given` what has been
# given so far, both as { animal => count }.
class ZakatHerdYear < ApplicationRecord
  STATUSES = %w[active due paid lapsed broken].freeze

  belongs_to :user
  has_many :zakat_kind_payments, dependent: :nullify

  validates :category, inclusion: { in: Zakat::LIVESTOCK_CATEGORIES }
  validates :status, inclusion: { in: STATUSES }
  validates :started_on, :ends_on, :anchor_on, presence: true

  scope :open, -> { where(status: %w[active due]) }

  def due? = status == "due"
  def active? = status == "active"

  def days_left(today = Date.current) = [ (ends_on - today).to_i, 0 ].max

  def percent_elapsed(today = Date.current)
    total = (ends_on - started_on).to_i
    return 100 unless total.positive?

    ((today - started_on).to_f / total * 100).round.clamp(0, 100)
  end

  # [[animal, count], ...] still to give out of `owed`, in the same form.
  def remaining(owed = due)
    owed.map { |animal, count| [ animal, count.to_i - given.fetch(animal, 0).to_i ] }.select { |_, count| count.positive? }
  end
end
