# Net zakatable wealth for each past day, rebuilt from the accounts' daily
# balances so the Hawl can start on the day the nisab was actually reached.
# Today's figure is the calculator's own. Income that has no daily record
# (stock income, rentals) is counted at its current level every day.
class Zakat::WealthHistory
  def initialize(calculator, from:, to: Date.current)
    @calculator = calculator
    @from = from
    @to = to
  end

  # Wealth after debts, before leaving out money already paid on.
  def raw_net(date)
    return @calculator.raw_net_wealth if date >= @to

    [ series.fetch(date, 0.to_d) + @calculator.standing_income, 0.to_d ].max
  end

  private
    def series
      @series ||= build_series
    end

    def build_series
      accounts = @calculator.accounts.select { |a| a.classification.present? }
      rows = Balance.where(account_id: accounts.map(&:id), date: ..@to).order(:date).group_by(&:account_id)

      totals = Hash.new(0.to_d)
      accounts.each do |account|
        account_rows = rows.fetch(account.id, [])
        index = 0
        current = nil
        (@from..@to).each do |date|
          while index < account_rows.size && account_rows[index].date <= date
            current = account_rows[index]
            index += 1
          end
          next unless current

          totals[date] += @calculator.component_amount(account, current.balance.to_d, current.cash_balance.to_d)
        end
      end
      totals
    end
end
