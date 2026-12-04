class AddZakatRuleFields < ActiveRecord::Migration[8.1]
  def change
    add_column :other_assets, :zakat_karat, :integer
    add_column :other_assets, :zakat_metal_use, :string
    add_column :other_assets, :zakat_debtor_status, :string
    add_column :other_assets, :zakat_debt_origin, :string
    add_column :other_assets, :zakat_debt_deferred, :boolean, default: false, null: false
    add_column :other_assets, :zakat_debt_since, :date

    # The money one receipt (a salary, a gift) covers, for the schools that
    # give each receipt its own year.
    add_column :zakat_cycles, :lot_net, :decimal, precision: 19, scale: 4
  end
end
