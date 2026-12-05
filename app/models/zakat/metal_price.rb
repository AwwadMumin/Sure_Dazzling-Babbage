# Live gold and silver prices for the nisab, with a one-minute cache.
class Zakat::MetalPrice
  URL = "https://api.gold-api.com/price/%s".freeze
  SYMBOLS = { "gold" => "XAU", "silver" => "XAG" }.freeze
  GRAMS_PER_TROY_OUNCE = BigDecimal("31.1034768")
  # Short, because the nisab follows the market through the business day.
  CACHE_TTL = 1.minute

  # Price of one gram of pure gold or silver in the given currency, or nil
  # when the live price cannot be had.
  def self.per_gram(metal, currency)
    live = quote(metal)
    return nil if live.nil?

    usd_per_gram = live[:usd_per_ounce].to_d / GRAMS_PER_TROY_OUNCE
    Money.new(usd_per_gram, "USD").exchange_to(currency).amount
  rescue StandardError => e
    Rails.logger.warn("Zakat metal price failed: #{e.class} - #{e.message}")
    nil
  end

  # When the live price in use was fetched, or nil when there is none.
  def self.fetched_at(metal)
    quote(metal)&.dig(:at)
  end

  def self.quote(metal)
    Rails.cache.fetch("zakat/metal_price/v2/#{metal}", expires_in: CACHE_TTL, skip_nil: true) do
      price = fetch(metal)
      if price
        remember(metal, price)
        { usd_per_ounce: price, at: Time.current }
      end
    end
  end
  private_class_method :quote

  # Never lets a failed write lose the price that was just fetched.
  def self.remember(metal, usd_per_ounce)
    ZakatMetalPrice.store(metal, usd_per_ounce.to_d / GRAMS_PER_TROY_OUNCE, "USD")
  rescue ActiveRecord::ActiveRecordError => e
    Rails.logger.warn("Zakat metal price not stored: #{e.class} - #{e.message}")
  end
  private_class_method :remember

  def self.fetch(metal)
    response = Faraday.get(format(URL, SYMBOLS.fetch(metal))) { |req| req.options.timeout = 5 }
    return nil unless response.success?

    JSON.parse(response.body)["price"]&.to_f
  end
  private_class_method :fetch
end
