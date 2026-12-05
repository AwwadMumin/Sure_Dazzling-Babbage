# Why the family holds a security in an account, for Zakat. Kept apart from
# Holding because holdings are rebuilt from trades on every sync.
class ZakatSecurityPurpose < ApplicationRecord
  PURPOSES = %w[long_term trading].freeze

  belongs_to :account
  belongs_to :security

  validates :purpose, inclusion: { in: PURPOSES }
  validates :dividends_amount, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :security_id, uniqueness: { scope: :account_id }
end
