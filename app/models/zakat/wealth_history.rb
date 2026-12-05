# Net zakatable wealth for each past day, rebuilt from the accounts' daily
# balances so the year can start on the day the nisab was actually reached.
# Today's figure is the calculator's own. What has no daily record (rentals,
# gold and silver, interest left out, debts set against other assets) is
# counted at its current level, and rentals and metals only from the day they
# were entered.
#
# Alongside the total it gives the cash-like part, whose rises are money
# received, and the trade-goods part, which the Maliki and Shafi'i schools
# judge at the year end only.
class Zakat::WealthHistory
  # Changes when any daily record before `before` is added, edited or removed.
  def self.fingerprint(calculator, before:)
    ids = calculator.accounts.select { |a| a.classification.present? }.map(&:id)

    Balance.where(account_id: ids, date: ...before).pick(
      Arel.sql("COUNT(*)"),
      Arel.sql("COALESCE(SUM(balance), 0)"),
      Arel.sql("COALESCE(SUM(cash_balance), 0)"),
      Arel.sql("COALESCE(SUM(balance * (date - DATE '2000-01-01')), 0)")
    ).map { |value| value.to_d.to_s("F") }.join(":")
  end

  def initialize(calculator, from:, to: Date.current)
    @calculator = calculator
    @from = from
    @to = to
  end

  # Wealth after debts, before leaving out money already paid on.
  def raw_net(date)
    return @calculator.raw_net_wealth if date >= @to

    [ series[:total].fetch(date, 0.to_d) + @calculator.standing_income(date), 0.to_d ].max
  end

  # Whether any account has a figure for that day.
  def recorded?(date) = date >= @to || series[:total].key?(date)

  # The cash-like part of the wealth that day (debts counted against it).
  def cash(date) = series[:cash].fetch(date, 0.to_d)

  # The part of the wealth that is trade goods that day.
  def trade(date) = series[:trade].fetch(date, 0.to_d)

  private
    def series
      @series ||= build_series
    end

    def build_series
      accounts = @calculator.accounts.select { |a| a.classification.present? }
      rows = balance_rows(accounts.map(&:id))

      totals = { total: Hash.new(0.to_d), cash: Hash.new(0.to_d), trade: Hash.new(0.to_d) }
      accounts.each do |account|
        account_rows = rows.fetch(account.id, [])
        parts = @calculator.component_parts_for(account)
        index = 0
        current = nil
        (@from..@to).each do |date|
          while index < account_rows.size && account_rows[index].date <= date
            current = account_rows[index]
            index += 1
          end
          balance, cash_balance = if date == @to && @to >= Date.current
            [ account.balance.to_d, account.cash_balance.to_d ]
          elsif current
            [ current.balance.to_d, current.cash_balance.to_d ]
          else
            next
          end

          cash, other, trade = parts.call(balance, cash_balance)
          totals[:total][date] += cash + other
          totals[:cash][date] += cash
          totals[:trade][date] += trade
        end
      end
      totals
    end

    # The rows inside the window, and for each account the last row before it,
    # which is what stands on the first day. Older rows are never read.
    def balance_rows(ids)
      columns = %i[account_id date balance cash_balance]
      latest_before = Balance.where(account_id: ids, date: ...@from).select("DISTINCT ON (account_id) id").order(:account_id, date: :desc)
      Balance.where(account_id: ids, date: @from..@to).or(Balance.where(id: latest_before))
             .select(*columns).order(:date).group_by(&:account_id)
    end
end
