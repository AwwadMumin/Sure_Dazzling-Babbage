module Zakat
  PURPOSES = %w[personal rental for_sale].freeze
  LIVESTOCK_CATEGORIES = %w[camels sheep cows].freeze
  METAL_CATEGORIES = %w[gold silver jewellery].freeze
  OTHER_ASSET_CATEGORIES = (METAL_CATEGORIES + LIVESTOCK_CATEGORIES + %w[money_owed crops]).freeze
  IRRIGATIONS = %w[rain mixed paid].freeze
  NISAB_BASES = %w[gold silver].freeze
  MADHHABS = %w[hanafi maliki shafii hanbali].freeze

  NISAB_GOLD_GRAMS = 85
  NISAB_SILVER_GRAMS = 595
  CALENDARS = %w[hijri gregorian].freeze
  # A lunar year is 354 days at 2.5%; a solar year is 365 days at 2.577%.
  HAWL_DAYS = { "hijri" => 354, "gregorian" => 365 }.freeze
  MONEY_RATES = { "hijri" => BigDecimal("0.025"), "gregorian" => BigDecimal("0.02577") }.freeze
end
