# The price of one gram of pure gold or silver on one day, kept each time it is
# fetched so that a past day can be valued at its own price.
class ZakatMetalPrice < ApplicationRecord
  validates :date, :metal, :price, :currency, presence: true

  def self.store(metal, price, currency, date: Date.current)
    upsert({ date: date, metal: metal, price: price, currency: currency }, unique_by: %i[metal date])
  end
end
