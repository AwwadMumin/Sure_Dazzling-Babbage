class AddZakatDividendsOutside < ActiveRecord::Migration[8.1]
  def change
    add_column :investments, :zakat_dividends_outside, :boolean, default: false, null: false
    add_column :zakat_security_purposes, :dividends_outside, :boolean, default: false, null: false
  end
end
