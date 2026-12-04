# Why the family holds a security in an account, for Zakat. Kept apart from
# Holding because holdings are rebuilt from trades on every sync.
class ZakatSecurityPurpose < ApplicationRecord
  PURPOSES = %w[long_term trading].freeze

  belongs_to :account
  belongs_to :security

  validates :purpose, inclusion: { in: PURPOSES }
  validates :security_id, uniqueness: { scope: :account_id }
end
