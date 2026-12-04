class Assistant::Function::GetZakatSummary < Assistant::Function
  class << self
    def name
      "get_zakat_summary"
    end

    def description
      <<~INSTRUCTIONS
        Use this to read where the user stands on Zakat, worked out by the madhhab they chose.

        This is great for answering questions like:
        - Do I owe Zakat? How much, and when does my year end?
        - What counts towards my Zakat and what was left out, and why?
        - What nisab is being used?

        It only reads. It never marks Zakat as paid. Amounts it lists under
        needs_scholar are NOT counted: tell the user a scholar must decide them
        and do not give a ruling on them. This is a calculation aid, not a fatwa.
      INSTRUCTIONS
    end
  end

  def strict_mode?
    false
  end

  def params_schema
    build_schema(required: [], properties: {})
  end

  def call(_params = {})
    return { error: "zakat_not_enabled", message: "Zakat is not turned on for this user. It can be enabled in Settings -> Preferences." } unless user.zakat_enabled?

    calc = Zakat::Calculator.new(user)
    tracker = Zakat::Tracker.new(user, calculator: calc)

    {
      disclaimer: "A calculation aid based on the chosen madhhab, not a fatwa. Ask a qualified scholar about anything marked needs_scholar.",
      madhhab: calc.rules.madhhab || "not_chosen",
      calendar: calc.calendar,
      currency: calc.currency,
      nisab: nisab_data(calc),
      wealth: calc.wealth_lines.map { |l| { name: l.name, amount: money(calc, l.amount), note: l.note }.compact },
      total_wealth: money(calc, calc.total_wealth),
      debts_deducted: money(calc, calc.debts),
      already_paid_and_excluded: money(calc, calc.excluded_amount),
      net_wealth: money(calc, calc.net_wealth),
      nisab_reached: calc.nisab_reached?,
      zakat_on_money_if_due_today: money(calc, calc.money_due),
      rate: "#{(calc.money_rate * 100).round(3).to_s('F')}%",
      open_years: tracker.open_cycles.map { |c| cycle_data(c) },
      exempt_in_this_school: calc.exempt_items.map { |n| notice(calc, n) },
      needs_scholar: calc.needs_scholar.map { |n| notice(calc, n) },
      currencies_without_exchange_rate: calc.unconverted_currencies.map(&:to_s),
      livestock_due: calc.herds.map { |h| { category: h.category, count: h.count, due: h.due } },
      crops_due: calc.harvests.map { |h| { kg: h.kg.to_f, irrigation: h.irrigation, due_kg: h.due_kg.to_f } }
    }
  end

  private
    def money(calc, amount)
      Money.new(amount, calc.currency).format
    end

    def nisab_data(calc)
      value = calc.nisab
      { basis: calc.nisab_basis, metal: calc.nisab_metal, value: value && money(calc, value) }
    end

    def cycle_data(cycle)
      { status: cycle.status, started_on: cycle.started_on, ends_on: cycle.ends_on, days_left: cycle.days_left }
    end

    def notice(calc, item)
      { name: item.name, amount: money(calc, item.amount), reason: item.reason }
    end
end
