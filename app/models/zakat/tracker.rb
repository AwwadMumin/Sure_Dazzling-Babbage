# Keeps a user's Hawl cycles up to date.
#
# A cycle starts the first day the zakatable wealth reaches the nisab and
# runs for one year (354 days on the Hijri calendar, 365 on the Gregorian).
# If the wealth falls below the nisab meanwhile, the Hanafi school keeps the
# year running, and the others reset it, so the next one starts when the
# wealth is back above the nisab. When the year ends with the wealth above the
# nisab, Zakat is due. Paying early closes the cycle and keeps the money it was
# paid on out of the calculation until the year would have ended.
class Zakat::Tracker
  def initialize(user, calculator: Zakat::Calculator.new(user))
    @user = user
    @calculator = calculator
  end

  attr_reader :calculator

  def open_cycle
    @user.zakat_cycles.open.order(:started_on).last
  end

  # Judges every day since the last time, from the start of one Hawl back the
  # first time, and updates the cycles.
  def refresh!
    nisab = calculator.nisab
    return unless nisab

    today = Date.current
    from = [ @user.zakat_evaluated_on || today - calculator.hawl_days, today ].min
    history = Zakat::WealthHistory.new(calculator, from: from, to: today)
    exclusions = @user.zakat_cycles.paid.to_a
    cycle = open_cycle

    (from..today).each do |date|
      wealth = history.raw_net(date) - excluded_on(exclusions, date)
      wealth = [ wealth, 0.to_d ].max
      cycle = advance(cycle, date, wealth, nisab)
    end

    @user.update_zakat_evaluated_on(today)
  end

  # Zakat on money for the cycle that is open: nil when none is.
  def due_amount
    cycle = open_cycle
    return nil unless cycle

    cycle.due? ? cycle.matured_net.to_d * calculator.money_rate : calculator.money_due
  end

  # Closes the open cycle as paid, recording what contributed to it. Does
  # nothing when no Zakat is owed on it.
  def pay!
    cycle = open_cycle
    return nil unless cycle

    net = cycle.due? ? cycle.matured_net.to_d : calculator.net_wealth
    # A running year owes nothing while the wealth is below the nisab.
    return nil unless net.positive? && (cycle.due? || net >= calculator.nisab.to_d)

    amount = net * calculator.money_rate
    cycle.update!(
      status: "paid", paid_on: Date.current, paid_amount: amount, paid_net: net, currency: calculator.currency,
      snapshot: snapshot_for(net, amount)
    )
    refresh!
    cycle
  end

  private
    def hanafi? = @user.zakat_madhhab == "hanafi"

    def excluded_on(cycles, date)
      cycles.select { |c| c.paid_on <= date && date < c.ends_on }.sum { |c| c.paid_net.to_d }
    end

    def advance(cycle, date, wealth, nisab)
      if cycle.nil?
        return nil if wealth < nisab

        @user.zakat_cycles.create!(
          started_on: date, ends_on: date + calculator.hawl_days, calendar: calculator.calendar,
          madhhab: @user.zakat_madhhab, status: "active"
        )
      elsif cycle.status == "active"
        if date >= cycle.ends_on
          if wealth >= nisab
            cycle.update!(status: "due", matured_on: date, matured_net: wealth)
            cycle
          else
            cycle.update!(status: hanafi? ? "lapsed" : "broken")
            nil
          end
        elsif wealth < nisab && !hanafi?
          cycle.update!(status: "broken")
          nil
        else
          cycle
        end
      else
        cycle
      end
    end

    def snapshot_for(net, amount)
      {
        "rate" => calculator.money_rate.to_s,
        "nisab" => calculator.nisab.to_s,
        "total_wealth" => calculator.total_wealth.to_s,
        "debts" => calculator.debts.to_s,
        "net_wealth" => net.to_s,
        "amount" => amount.to_s,
        "paid_flag" => true,
        "lines" => calculator.wealth_lines.map { |l| { "name" => l.name, "amount" => l.amount.to_s, "paid" => true } },
        "excluded" => calculator.exclusions.map { |c| { "paid_on" => c.paid_on.iso8601, "amount" => c.paid_net.to_s } },
        "herds" => calculator.herds.map { |h| { "name" => h.account.name, "category" => h.category, "count" => h.count, "due" => h.due } },
        "harvests" => calculator.harvests.map { |h| { "name" => h.account.name, "kg" => h.kg.to_s, "irrigation" => h.irrigation, "due_kg" => h.due_kg.to_s } }
      }
    end
end
