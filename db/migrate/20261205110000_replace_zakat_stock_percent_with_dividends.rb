class ReplaceZakatStockPercentWithDividends < ActiveRecord::Migration[8.1]
  # A long-term stock owes Zakat on the dividends paid to the owner, not on a
  # share of its value, so the owner gives an amount instead of a percentage.
  def change
    remove_column :zakat_security_purposes, :zakatable_percent, :decimal, precision: 7, scale: 4
    add_column :zakat_security_purposes, :dividends_amount, :decimal, precision: 19, scale: 4
    remove_column :investments, :zakat_zakatable_percent, :decimal, precision: 7, scale: 4
    add_column :investments, :zakat_dividends, :decimal, precision: 19, scale: 4
  end
end
