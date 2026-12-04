# Keeps a user's Hawl cycles up to date.
#
# A year starts the first day the zakatable wealth reaches the nisab and runs
# for one complete lunar year (see Zakat::Calculator#year_end). What happens
# on the way depends on the school (Zakat::Rules):
#
# * Hanafi: one cycle. Money received joins it, a dip below the nisab does not
#   matter, and only losing all the wealth breaks it. Zakat is due if the
#   wealth is above the nisab when the year ends.
# * Maliki, Shafi'i, Hanbali: every receipt (a salary, a gift, a sale) is a
#   "lot" with its own year from the day it arrives, so there can be several
#   cycles at once. A dip below the nisab breaks the years that are running; the
#   Maliki and Shafi'i schools judge trade goods at the year end only.
#   Spending takes from the newest lot first, so the old money keeps its year.
#
# Paying early closes a cycle and keeps the money it was paid on out of the
# calculation until the year would have ended.
class Zakat::Tracker
  # A rise in cash smaller than this share of the nisab is taken to be growth
  # of the money already held, not a new receipt.
  RECEIPT_MINIMUM = BigDecimal("0.005")

  def initialize(user, calculator: Zakat::Calculator.new(user))
    @user = user
    @calculator = calculator
  end

  attr_reader :calculator

  def rules = calculator.rules

  # Every cycle that is still running or due, oldest first.
  def open_cycles
    @user.zakat_cycles.open.order(:started_on).to_a
  end

  # The one to show: a cycle that is due, otherwise the one ending first.
  def open_cycle
    cycles = open_cycles
    cycles.find(&:due?) || cycles.min_by(&:ends_on)
  end

  # Judges every day since the last time, from one year back the first time,
  # and updates the cycles. When the records of days already judged, or the
  # choices they are judged by, have changed, every unpaid year is worked out
  # again from the first tracked day.
  def refresh!
    return unless calculator.nisab

    @user.with_lock { evaluate }
  end

  # Zakat on money owed now, on completed years only: nil when no year is open.
  def due_amount
    cycles = open_cycles
    return nil if cycles.empty?

    cycles.select(&:due?).sum(0.to_d) { |c| amount_on(c, c.matured_net.to_d) }
  end

  # What the years still running would come to if nothing changed. Not owed yet.
  def expected_amount
    open_cycles.reject(&:due?).sum(0.to_d) { |c| expected_on(c) }
  end

  # The same for one running year.
  def expected_on(cycle)
    return calculator.money_due unless rules.separate_receipts?

    amount_on(cycle, cycle.lot_net.to_d)
  end

  # What marking as paid would record now, early payment included.
  def payable_amount
    payable_cycles.sum(0.to_d) { |c| amount_on(c, payable_net(c)) }
  end

  # Whether Zakat on this cycle may be paid now: once the year is complete, or
  # early where the school allows it and the nisab is owned.
  def payable?(cycle)
    return false unless payable_net(cycle).positive?
    return false if opened_by_todays_payment?(cycle)

    cycle.due? || (calculator.nisab_reached? && rules.early_payment_allowed?(cycle.days_left))
  end

  def payable_cycles = open_cycles.select { |c| payable?(c) }

  # Closes what can be paid as paid, recording what contributed to it; does
  # nothing when no Zakat is owed. Several
  # lots paid together are logged as one payment on the first of them.
  def pay!
    # Locked so that two requests at once cannot both pay the same money.
    @user.with_lock { record_payment }
  end

  private
    def evaluate
      today = Date.current
      last = @user.zakat_evaluated_on
      tracked_from = @user.zakat_tracked_from ||
        [ @user.zakat_cycles.minimum(:started_on), today - calculator.hawl_days ].compact.min
      rebuild = last.present? && @user.zakat_history_fingerprint.present? &&
        @user.zakat_history_fingerprint != fingerprint(before: last)

      from = rebuild ? tracked_from : [ last || today - calculator.hawl_days, today ].min
      replay(from, today, rebuild: rebuild)

      @user.update_zakat_tracking(
        evaluated_on: today, tracked_from: tracked_from,
        fingerprint: fingerprint(before: today)
      )
    end

    # What the past was judged on: the choices that decide what counts, and the
    # daily records. The calendar is left out (a running year keeps its own) and
    # so are typed prices, which say what a metal is worth now.
    def fingerprint(before:)
      choices = [
        @user.zakat_madhhab, @user.zakat_nisab_basis, @user.zakat_gold_nisab_grams,
        @user.zakat_debt_mode, @user.zakat_include_interest?, @user.zakat_crypto_status
      ]

      "#{choices.join(",")}|#{Zakat::WealthHistory.fingerprint(calculator, before: before)}"
    end

    def replay(from, to, rebuild:)
      nisab = calculator.nisab
      paid = @user.zakat_cycles.paid.to_a
      # Back far enough to see whether money paid on early has been held since.
      reach = paid.select { |c| c.ends_on > from }.map(&:paid_on)
      history = Zakat::WealthHistory.new(calculator, from: [ from, *reach ].min, to: to)
      forget_unpaid_cycles if rebuild

      cycles = open_cycles
      @previous_cash = history.cash(from)

      (from..to).each do |date|
        paid_today = rebuild ? paid.select { |c| c.paid_on == date } : []

        if paid_today.any?
          # As it happened: judge the day, close what was paid, judge it again
          # without that money.
          cycles = judge(cycles, history, date, paid - paid_today, nisab)
          cycles = close_paid(cycles, paid_today)
        end

        cycles = judge(cycles, history, date, paid, nisab)
      end
    end

    def judge(cycles, history, date, paid, nisab)
      wealth = [ history.raw_net(date) - Zakat::Exclusions.held(paid, history, date), 0.to_d ].max
      return advance_lots(cycles, date, wealth, history.cash(date), history.trade(date), nisab) if rules.separate_receipts?

      [ advance_single(cycles.first, date, wealth, nisab) ].compact.select(&:open?)
    end

    # A year keeps the calendar it began on, even when it is worked out again.
    def forget_unpaid_cycles
      unpaid = @user.zakat_cycles.where.not(status: "paid")
      @began_with = unpaid.to_h { |c| [ c.started_on, [ c.calendar, c.ends_on ] ] }
      unpaid.destroy_all
    end

    # Takes out of a replay the years that a recorded payment closed.
    def close_paid(cycles, paid_today)
      paid_today.each do |payment|
        match = cycles.find { |c| c.started_on == payment.started_on } || cycles.find(&:due?) || cycles.first
        next unless match

        cycles -= [ match ]
        match.destroy!
      end
      cycles
    end

    def record_payment
      payable = payable_cycles
      return nil if payable.empty?

      parts = payable.map do |cycle|
        net = payable_net(cycle)
        [ cycle, net, amount_on(cycle, net) ]
      end
      total_net = parts.sum { |_, net, _| net }
      total_amount = parts.sum { |_, _, amount| amount }
      snapshot = snapshot_for(total_net, total_amount, parts)

      parts.each_with_index do |(cycle, net, amount), index|
        cycle.update!(
          status: "paid", paid_on: Date.current, paid_amount: amount, paid_net: net, currency: calculator.currency,
          snapshot: index.zero? ? snapshot : { "grouped" => true }
        )
      end
      refresh!
      parts.first.first
    end

    def hanafi? = rules.hanafi?

    # A year keeps the rate of the calendar it began on.
    def rate_for(cycle) = Zakat::MONEY_RATES.fetch(cycle.calendar)

    def amount_on(cycle, net) = calculator.round_down(net * rate_for(cycle))

    # Paying a year that has already ended opens the next one the same day, on
    # the same money. A second click must not pay that one too.
    def opened_by_todays_payment?(cycle)
      !cycle.due? && cycle.started_on == Date.current && @user.zakat_cycles.paid.exists?(paid_on: Date.current)
    end

    def lot_net(cycle) = cycle.due? ? cycle.matured_net.to_d : cycle.lot_net.to_d

    def payable_net(cycle)
      return lot_net(cycle) if rules.separate_receipts?

      cycle.due? ? cycle.matured_net.to_d : calculator.net_wealth
    end

    def start_cycle(date, lot_net: nil)
      calendar, ends_on = @began_with&.fetch(date, nil) || [ calculator.calendar, calculator.year_end(date) ]

      @user.zakat_cycles.create!(
        started_on: date, ends_on: ends_on, calendar: calendar,
        madhhab: @user.zakat_madhhab, status: "active", lot_net: lot_net
      )
    end

    # One cycle for the whole wealth (Hanafi, or no school chosen).
    def advance_single(cycle, date, wealth, nisab)
      if cycle.nil?
        wealth < nisab ? nil : start_cycle(date)
      elsif cycle.status == "active"
        if date >= cycle.ends_on
          if wealth >= nisab
            cycle.update!(status: "due", matured_on: date, matured_net: wealth)
            cycle
          else
            cycle.update!(status: hanafi? ? "lapsed" : "broken")
            nil
          end
        elsif hanafi? && wealth.zero?
          cycle.update!(status: "broken")
          nil
        elsif rules.dip_breaks_year? && wealth < nisab
          cycle.update!(status: "broken")
          nil
        else
          cycle
        end
      else
        cycle
      end
    end

    # One cycle per receipt. Returns the cycles still open.
    def advance_lots(cycles, date, wealth, cash, trade, nisab)
      cycles.each { |c| c.update!(lot_net: wealth) if c.status == "active" && c.lot_net.nil? }

      cycles.select { |c| c.status == "active" && date >= c.ends_on }.each do |c|
        if wealth >= nisab
          c.update!(status: "due", matured_on: date, matured_net: c.lot_net)
        else
          c.update!(status: "broken")
        end
      end

      if wealth < nisab && !trade_dominant?(wealth, trade)
        cycles.select { |c| c.status == "active" }.each { |c| c.update!(status: "broken") }
      end
      cycles = cycles.select(&:open?)

      delta = wealth - cycles.sum { |c| lot_net(c) }
      if delta.positive? && wealth >= nisab
        cycles = add_to_lots(cycles, date, delta, [ cash - @previous_cash, 0.to_d ].max, nisab)
      elsif delta.negative?
        cycles = take_from_lots(cycles, -delta)
      end

      @previous_cash = cash
      cycles
    end

    # Maliki and Shafi'i judge trade goods at the year end only, so a dip does
    # not break the year while trade goods are most of the wealth.
    def trade_dominant?(wealth, trade)
      rules.trade_judged_at_end? && trade.positive? && trade >= wealth - trade
    end

    # Cash that came in starts its own year; the rest of the rise is growth of
    # what is already held and follows it.
    def add_to_lots(cycles, date, delta, cash_in, nisab)
      active = cycles.select { |c| c.status == "active" }
      receipt = active.empty? ? delta : [ cash_in, delta ].min
      receipt = 0.to_d if receipt < nisab * RECEIPT_MINIMUM && active.any?

      cycles += [ start_cycle(date, lot_net: receipt) ] if receipt.positive?
      growth = delta - receipt
      if growth.positive?
        newest = cycles.select { |c| c.status == "active" }.last
        if newest
          newest.update!(lot_net: newest.lot_net.to_d + growth)
        else
          cycles += [ start_cycle(date, lot_net: growth) ]
        end
      end
      cycles
    end

    def take_from_lots(cycles, amount)
      cycles.select { |c| c.status == "active" }.reverse_each do |c|
        break unless amount.positive?

        taken = [ c.lot_net.to_d, amount ].min
        amount -= taken
        remaining = c.lot_net.to_d - taken
        remaining.positive? ? c.update!(lot_net: remaining) : c.update!(lot_net: 0, status: "broken")
      end
      cycles.select(&:open?)
    end

    def snapshot_for(net, amount, parts)
      snapshot = {
        "rate" => rate_for(parts.first.first).to_s,
        "nisab" => calculator.nisab.to_s,
        "total_wealth" => calculator.total_wealth.to_s,
        "debts" => calculator.debts.to_s,
        "net_wealth" => net.to_s,
        "amount" => amount.to_s,
        "total_net" => net.to_s,
        "total_amount" => amount.to_s,
        "paid_flag" => true,
        "lines" => calculator.wealth_lines.map { |l| { "name" => l.name, "amount" => l.amount.to_s, "paid" => true } },
        "excluded" => calculator.exclusions.map { |c| { "paid_on" => c.paid_on.iso8601, "amount" => c.paid_net.to_s } },
        "herds" => calculator.herds.map { |h| { "name" => h.name, "category" => h.category, "count" => h.count, "due" => h.due } },
        "harvests" => calculator.harvests.map { |h| { "name" => h.account.name, "kg" => h.kg.to_s, "irrigation" => h.irrigation, "due_kg" => h.due_kg.to_s } }
      }
      snapshot["lots"] = parts.map { |c, n, a| { "started_on" => c.started_on.iso8601, "ends_on" => c.ends_on.iso8601, "net" => n.to_s, "amount" => a.to_s } } if rules.separate_receipts?
      snapshot
    end
end
