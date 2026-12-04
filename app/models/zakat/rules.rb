# The Zakat thresholds and rates for one madhhab. Every madhhab starts from the
# same figures; a school's entry in OVERRIDES holds where it differs.
class Zakat::Rules
  DEFAULTS = {
    crop_threshold_kg: 650,
    crop_rates: { "rain" => BigDecimal("0.10"), "mixed" => BigDecimal("0.075"), "paid" => BigDecimal("0.05") },
    livestock_thresholds: { "camels" => 5, "cows" => 30, "sheep" => 40 },
    # Debts the family owes are taken off the zakatable money.
    deduct_debts: true,
    # Worn gold and silver jewellery counts.
    jewellery_zakatable: true
  }.freeze

  OVERRIDES = {
    "hanafi" => {},
    "maliki" => { jewellery_zakatable: false },
    "shafii" => { jewellery_zakatable: false, deduct_debts: false },
    "hanbali" => { jewellery_zakatable: false }
  }.freeze

  def self.for(madhhab)
    new(OVERRIDES.key?(madhhab) ? madhhab : nil)
  end

  attr_reader :madhhab

  def initialize(madhhab)
    @madhhab = madhhab
    @config = DEFAULTS.deep_merge(OVERRIDES.fetch(madhhab, {}))
  end

  def deduct_debts? = @config[:deduct_debts]

  def jewellery_zakatable? = @config[:jewellery_zakatable]

  def crop_threshold_kg = @config[:crop_threshold_kg]

  def crop_rate(irrigation) = @config[:crop_rates].fetch(irrigation, @config[:crop_rates]["rain"])

  def livestock_threshold(category) = @config[:livestock_thresholds].fetch(category)

  # Kilos due on a harvest: nothing below the threshold, otherwise the rate on
  # the whole harvest.
  def crop_due_kg(kg, irrigation)
    kg = kg.to_d
    return 0.to_d if kg < crop_threshold_kg

    kg * crop_rate(irrigation)
  end

  # What is owed on a herd, as [[animal_key, count], ...]; empty below the
  # threshold. Animal keys are translated under zakat.animals.
  def livestock_due(category, count)
    count = count.to_i
    return [] if count < livestock_threshold(category)

    case category
    when "camels" then camels_due(count)
    when "cows" then cows_due(count)
    when "sheep" then sheep_due(count)
    else []
    end
  end

  private
    def camels_due(count)
      case count
      when 5..24 then [ [ "sheep", count / 5 ] ]
      when 25..35 then [ [ "bint_makhad", 1 ] ]
      when 36..45 then [ [ "bint_labun", 1 ] ]
      when 46..60 then [ [ "hiqqa", 1 ] ]
      when 61..75 then [ [ "jadha", 1 ] ]
      when 76..90 then [ [ "bint_labun", 2 ] ]
      when 91..120 then [ [ "hiqqa", 2 ] ]
      else
        labun, hiqqa = best_combination(count, 40, 50)
        [ [ "bint_labun", labun ], [ "hiqqa", hiqqa ] ].reject { |_, n| n.zero? }
      end
    end

    def cows_due(count)
      tabi, musinna = best_combination(count, 30, 40)
      [ [ "tabi", tabi ], [ "musinna", musinna ] ].reject { |_, n| n.zero? }
    end

    def sheep_due(count)
      n = case count
      when 40..120 then 1
      when 121..200 then 2
      when 201..399 then 3
      else count / 100
      end
      [ [ "sheep", n ] ]
    end

    # How many of each animal covers the most of the herd (a of size_a, b of
    # size_b), leaving the least over.
    def best_combination(count, size_a, size_b)
      (0..count / size_b).map { |b| [ (count - b * size_b) / size_a, b ] }
                         .min_by { |a, b| [ count - a * size_a - b * size_b, -b ] }
    end
end
