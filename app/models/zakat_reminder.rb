# A reminder that was sent, so that it is not sent again.
class ZakatReminder < ApplicationRecord
  belongs_to :user
end
