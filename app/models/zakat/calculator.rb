# Works out what one user owes in Zakat from the accounts they own.
#
# Money-like wealth is added up in the family currency: cash, trading stocks
# at full value, long-term stocks at the income they earned over the last
# year, assets for sale at full value, rented assets at their rental income,
# and money owed to the family. Debts come off that total. Livestock and crops
# are owed in kind, so they are worked out separately.
class Zakat::Calculator
  Line = Data.define(:key, :name, :amount, :note)
  Herd = Data.define(:account, :category, :count, :due)
  Harvest = Data.define(:account, :kg, :irrigation, :due_kg)

  attr_reader :user, :family, :rules

  def initialize(user)
    @user = user
    @family = user.family
    @rules = Zakat::Rules.for(user.zakat_madhhab)
  end

  def currency = family.currency

  def accounts
    @accounts ||= family.accounts.where(owner_id: user.id).visible.includes(:accountable).to_a
  end

  # --- Nisab ---------------------------------------------------------------

  def nisab_basis = user.zakat_nisab_basis

  def metal_price_per_gram(metal)
    user.zakat_metal_price_override(metal) || Zakat::MetalPrice.per_gram(metal, currency)
  end

  # nil when the price in use is one the user typed in, or none could be fetched.
  def metal_price_fetched_at(metal)
    metal_price_overridden?(metal) ? nil : Zakat::MetalPrice.fetched_at(metal)
  end

  def metal_price_overridden?(metal) = user.zakat_metal_price_override(metal).present?

  def nisab_grams
    nisab_basis == "gold" ? Zakat::NISAB_GOLD_GRAMS : Zakat::NISAB_SILVER_GRAMS
  end

  # nil when no price is available.
  def nisab
    price = metal_price_per_gram(nisab_basis)
    price && price * nisab_grams
  end

  # --- Year -----------------------------------------------------------------

  def calendar = user.zakat_calendar

  def hawl_days = Zakat::HAWL_DAYS.fetch(calendar)

  def money_rate = Zakat::MONEY_RATES.fetch(calendar)

  # --- Money ---------------------------------------------------------------

  def wealth_lines
    @wealth_lines ||= [ cash_line, trading_stocks_line, long_term_income_line, metals_line, for_sale_line, rental_line, owed_to_family_line ].compact
  end

  def total_wealth = wealth_lines.sum(&:amount)

  # Currencies with no exchange rate, whose amounts are missing from the figures.
  def unconverted_currencies
    total_wealth
    debts
    @unconverted.to_a
  end

  def debts
    @debts ||= rules.deduct_debts? ? accounts.select { |a| a.classification == "liability" }.sum { |a| convert(a.balance, a.currency) } : 0.to_d
  end

  # Wealth after debts, before leaving out money already paid on.
  def raw_net_wealth = [ total_wealth - debts, 0.to_d ].max

  # Money already paid Zakat on stays out of new calculations until the year
  # it was paid for is over.
  def exclusions
    @exclusions ||= user.zakat_cycles.paid.to_a.select { |c| c.excluding?(Date.current) }
  end

  def excluded_amount = [ exclusions.sum { |c| c.paid_net.to_d }, raw_net_wealth ].min

  def net_wealth = raw_net_wealth - excluded_amount

  def nisab_reached?
    threshold = nisab
    !threshold.nil? && net_wealth >= threshold
  end

  def money_due = nisab_reached? ? net_wealth * money_rate : 0.to_d

  # Share of the investment holdings kept to trade, whose value counts in
  # full; the rest are long-term and count only through their income.
  def trading_fraction
    @trading_fraction ||= begin
      total = holdings.sum { |h| convert(h.amount_in_account_currency(unconvertible: 0), h.account.currency) }
      trading = holdings.select { |h| purpose_for(h) == "trading" }.sum { |h| convert(h.amount_in_account_currency(unconvertible: 0), h.account.currency) }
      total.positive? ? trading / total : 0.to_d
    end
  end

  # Income that counts whatever the day: long-term stock income and rentals.
  def standing_income
    wealth_lines.select { |l| %i[long_term_income rental_income].include?(l.key) }.sum(&:amount)
  end

  # What one account adds to the zakatable wealth with the given balances, in
  # the family currency; negative for a debt.
  def component_amount(account, balance, cash_balance)
    rate = convert(1, account.currency)
    amount = case account.accountable_type
    when "Depository" then account.classification == "asset" ? balance : 0
    when "Investment" then cash_balance + (balance - cash_balance) * trading_fraction
    when "Vehicle", "Property" then account.accountable.zakat_purpose == "for_sale" ? balance : 0
    when "OtherAsset" then counted_other_asset?(account) ? balance : 0
    else 0
    end
    amount -= balance if rules.deduct_debts? && account.classification == "liability"
    amount.to_d * rate
  end

  # --- In kind -------------------------------------------------------------

  def herds
    @herds ||= other_assets.select { |a| Zakat::LIVESTOCK_CATEGORIES.include?(a.accountable.zakat_category) }.map do |account|
      category = account.accountable.zakat_category
      count = account.accountable.zakat_quantity.to_i
      Herd.new(account: account, category: category, count: count, due: rules.livestock_due(category, count))
    end
  end

  def harvests
    @harvests ||= other_assets.select { |a| a.accountable.zakat_category == "crops" }.map do |account|
      kg = account.accountable.zakat_quantity.to_d
      irrigation = account.accountable.zakat_irrigation
      Harvest.new(account: account, kg: kg, irrigation: irrigation, due_kg: rules.crop_due_kg(kg, irrigation))
    end
  end

  private
    def other_assets
      @other_assets ||= accounts.select { |a| a.accountable_type == "OtherAsset" }
    end

    def convert(amount, from_currency)
      Money.new(amount, from_currency).exchange_to(currency).amount
    rescue Money::ConversionError
      (@unconverted ||= Set.new) << from_currency
      0.to_d
    end

    def of_type(type) = accounts.select { |a| a.accountable_type == type && a.classification == "asset" }

    def line(key, amount, note = nil)
      Line.new(key: key, name: I18n.t("zakat.wealth.#{key}"), amount: amount, note: note)
    end

    def cash_line
      cash = of_type("Depository").sum { |a| convert(a.balance, a.currency) } +
             of_type("Investment").sum { |a| convert(a.cash_balance, a.currency) }
      line(:cash, cash)
    end

    def purposes
      @purposes ||= ZakatSecurityPurpose.where(account_id: accounts.map(&:id)).index_by { |p| [ p.account_id, p.security_id ] }
    end

    def purpose_for(holding)
      purposes[[ holding.account_id, holding.security_id ]]&.purpose || "long_term"
    end

    def holdings
      @holdings ||= of_type("Investment").flat_map { |a| a.current_holdings.to_a }
    end

    def trading_stocks_line
      total = holdings.select { |h| purpose_for(h) == "trading" }.sum { |h| convert(h.amount_in_account_currency(unconvertible: 0), h.account.currency) }
      line(:trading_stocks, total)
    end

    # Income (dividends and interest) booked in the last year on long-term
    # holdings, and interest not tied to a security.
    def long_term_income_line
      long_term_ids = holdings.select { |h| purpose_for(h) == "long_term" }.map { |h| [ h.account_id, h.security_id ] }.to_set
      entries = Entry.where(account_id: of_type("Investment").map(&:id), entryable_type: "Trade", excluded: false)
                     .where(date: 1.year.ago.to_date..Date.current)
                     .joins("INNER JOIN trades ON trades.id = entries.entryable_id")
                     .where(trades: { investment_activity_label: %w[Dividend Interest] })
                     .select("entries.account_id, entries.currency, entries.amount, trades.security_id")
      total = entries.sum do |e|
        next 0.to_d unless long_term_ids.include?([ e.account_id, e.security_id ]) || security_cash?(e.security_id)

        # Income is stored as a negative (inflow) entry amount.
        convert(e.amount.abs, e.currency)
      end
      line(:long_term_income, total)
    end

    def security_cash?(security_id)
      @cash_security_ids ||= Security.where(id: Trade.where(investment_activity_label: "Interest").select(:security_id)).select(&:cash?).to_set(&:id)
      @cash_security_ids.include?(security_id)
    end

    def for_sale_line
      total = (of_type("Vehicle") + of_type("Property")).select { |a| a.accountable.zakat_purpose == "for_sale" }
                                                         .sum { |a| convert(a.balance, a.currency) }
      line(:for_sale, total)
    end

    def rental_line
      total = (of_type("Vehicle") + of_type("Property")).select { |a| a.accountable.zakat_purpose == "rental" }
                                                         .sum { |a| convert(a.accountable.zakat_rental_income.to_d, a.currency) }
      line(:rental_income, total)
    end

    def counted_other_asset?(account)
      case account.accountable.zakat_category
      when "gold", "silver", "money_owed" then true
      when "jewellery" then rules.jewellery_zakatable?
      else false
      end
    end

    def metals_line
      total = other_assets.select { |a| Zakat::METAL_CATEGORIES.include?(a.accountable.zakat_category) && counted_other_asset?(a) }
                          .sum { |a| convert(a.balance, a.currency) }
      line(:metals, total)
    end

    def owed_to_family_line
      total = other_assets.select { |a| a.accountable.zakat_category == "money_owed" }.sum { |a| convert(a.balance, a.currency) }
      line(:money_owed, total)
    end
end
