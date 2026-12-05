# The Zakat rules of one madhhab: thresholds, how the year is judged, how
# debts and money owed are treated. The figures for crops and livestock are
# the same for every school; the rest follows ZAKAT_INDIVIDUAL_RULES v3.
class Zakat::Rules
  DEFAULTS = {
    # 612 kg is the lowest reading of five awsuq; below the upper bound the
    # result depends on which reading is followed.
    crop_threshold_kg: 612,
    crop_disputed_below_kg: 744,
    crop_rates: { "rain" => BigDecimal("0.10"), "mixed" => BigDecimal("0.075"), "paid" => BigDecimal("0.05") },
    livestock_thresholds: { "camels" => 5, "cows" => 30, "sheep" => 40 }
  }.freeze

  # hawl:       how a dip below the nisab during the year is judged
  #               :both_ends   only the start and the end matter; losing everything breaks it
  #               :whole_year  the nisab must hold all year
  #               :cash_whole_year  as :whole_year, but trade goods are judged at the year end only
  # receipts:   :join   money received joins the open year
  #             :separate   every receipt has its own year from the day it arrives
  # debts:      :all_types  a debt blocks Zakat on all wealth
  #             :cash_only  a debt blocks Zakat on cash only
  #             :none       a debt never blocks Zakat
  # early_days: how long before the year ends Zakat may be paid; nil = no limit
  PROFILES = {
    "hanafi" => { hawl: :both_ends, receipts: :join, debts: :all_types, early_days: nil, worn_jewelry: true },
    "maliki" => { hawl: :cash_whole_year, receipts: :separate, debts: :cash_only, early_days: 30, worn_jewelry: false },
    "shafii" => { hawl: :cash_whole_year, receipts: :separate, debts: :none, early_days: 365, worn_jewelry: false },
    "hanbali" => { hawl: :whole_year, receipts: :separate, debts: :all_types, early_days: 730, worn_jewelry: false },
    # No school chosen yet: one year, reset by a dip, debts deducted.
    nil => { hawl: :whole_year, receipts: :join, debts: :all_types, early_days: nil, worn_jewelry: false }
  }.freeze

  # How gold and silver reach the nisab (money and goods help either one):
  #   :value  gold, silver and money are added by value
  #   :parts  each is added as a share of its own nisab
  #   :none   gold and silver are not added to each other
  COMBINE = { "hanafi" => :value, "maliki" => :parts, "shafii" => :none, "hanbali" => :parts, nil => :value }.freeze

  # How money owed to the family is treated.
  #   mode:  :yearly         counted with the wealth every year
  #          :at_collection  counted when it is collected
  #          :none           no Zakat; a new year starts when it is collected
  #          :needs_scholar  the sources disagree, so it is left out of the total
  #   years: :all (every year it was owed) or :one
  Receivable = Data.define(:mode, :years)

  def self.for(madhhab)
    new(PROFILES.key?(madhhab) ? madhhab : nil)
  end

  attr_reader :madhhab

  def initialize(madhhab)
    @madhhab = madhhab
    @config = DEFAULTS
    @profile = PROFILES.fetch(madhhab)
  end

  def hanafi? = madhhab == "hanafi"
  def hawl = @profile[:hawl]
  def separate_receipts? = @profile[:receipts] == :separate
  def debt_effect = @profile[:debts]
  def metal_combining = COMBINE.fetch(madhhab)
  def worn_jewelry_counts? = @profile[:worn_jewelry]
  alias_method :jewellery_zakatable?, :worn_jewelry_counts?

  # A dip below the nisab breaks the year in this school.
  def dip_breaks_year? = hawl != :both_ends
  # Trade goods are judged at the year end only.
  def trade_judged_at_end? = hawl == :cash_whole_year

  # Days before the year ends that Zakat may still be paid early; nil for no limit.
  def early_payment_days = @profile[:early_days]

  def early_payment_allowed?(days_left)
    early_payment_days.nil? || days_left <= early_payment_days
  end

  # Grams of pure metal in the nisab.
  def nisab_grams(metal, gold_grams: nil)
    return gold_grams.to_d if metal == "gold" && gold_grams && !hanafi?

    Zakat::NISAB_GRAMS.fetch(hanafi? ? "hanafi" : "default").fetch(metal)
  end

  # `status` and `origin` are a Zakat::DEBTOR_STATUSES / DEBT_ORIGINS value.
  def receivable(status, origin, deferred: false)
    return Receivable.new(:none, :one) if origin == "gift_or_inheritance"

    case madhhab
    when "hanafi" then hanafi_receivable(status, origin)
    when "maliki" then Receivable.new(origin == "dowry_khul_diya" ? :none : :at_collection, :one)
    when "shafii" then shafii_receivable(status, deferred)
    when "hanbali" then hanbali_receivable(status)
    else Receivable.new(:yearly, :all)
    end
  end

  # A child owes no Zakat on money, gold and goods in this school.
  def child_exempt? = hanafi?

  # The value of the animal, or of the food for Zakat al-Fitr, may be given instead.
  def pay_by_value? = hanafi?

  def deduct_debts? = debt_effect != :none

  # Abu Hanifa set no nisab for crops: any harvest owes.
  def crop_threshold_kg = hanafi? ? 0 : @config[:crop_threshold_kg]

  # Whether the owner's debt comes off a harvest. Maliki and Shafi'i: no. For
  # the others the sources conflict (v5 5.21), so a scholar has to say.
  def crop_debt_deduction = %w[maliki shafii].include?(madhhab) ? :none : :needs_scholar

  # Owed on the threshold in use, but not on every reading of it.
  def crop_disputed?(kg) = !hanafi? && kg.to_d >= crop_threshold_kg && kg.to_d < @config[:crop_disputed_below_kg]

  def crop_rate(irrigation) = @config[:crop_rates].fetch(irrigation, @config[:crop_rates]["rain"])

  def livestock_threshold(category) = @config[:livestock_thresholds].fetch(category)

  # Whether animals kept this way owe Zakat as animals (rules v5, 5.20): the
  # majority ask for grazing, Maliki counts fed animals too, and working
  # animals are exempt. Unknown (nil) is for a scholar, so it is not counted.
  def livestock_counts?(grazing_status)
    case grazing_status
    when "grazing" then true
    when "fed" then madhhab == "maliki"
    else false
    end
  end

  # Every valid way to pay what a herd owes. Large herds of camels and cattle
  # can fit two sizes of animal equally well (200 camels: 4 hiqqa or 5 bint
  # labun); the owner chooses. The first is `livestock_due`.
  def livestock_options(category, count)
    due = livestock_due(category, count)
    count = count.to_i

    sizes = case category
    when "camels" then [ [ "bint_labun", 40 ], [ "hiqqa", 50 ] ] if count > 120
    when "cows" then [ [ "tabi", 30 ], [ "musinna", 40 ] ] if due.any?
    end
    return [ due ].reject(&:empty?) unless sizes

    (first, size_a), (second, size_b) = sizes
    combos = (0..count / size_b).map { |b| [ (count - b * size_b) / size_a, b ] }
    left = ->((a, b)) { count - a * size_a - b * size_b }
    best = combos.map(&left).min
    others = combos.select { |c| left.(c) == best }.map { |a, b| [ [ first, a ], [ second, b ] ].reject { |_, n| n.zero? } }
    [ due ] | others
  end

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

    # Abu Hanifa's grades: a loan or the price of trade goods is strong; the
    # price of other goods is medium (its threshold is disputed); a dowry is weak.
    def hanafi_receivable(status, origin)
      return Receivable.new(:none, :one) if status == "denied_no_proof"
      return Receivable.new(:needs_scholar, :all) if status == "denied_with_proof"

      case origin
      when "dowry_khul_diya" then Receivable.new(:none, :one)
      when "non_trade_sale" then Receivable.new(:needs_scholar, :all)
      else Receivable.new(:at_collection, :all)
      end
    end

    def shafii_receivable(status, deferred)
      solvent = status == "solvent_acknowledged"
      Receivable.new(solvent && !deferred ? :yearly : :at_collection, :all)
    end

    def hanbali_receivable(status)
      return Receivable.new(:needs_scholar, :all) if status == "denied_no_proof"

      Receivable.new(:at_collection, :all)
    end
end
