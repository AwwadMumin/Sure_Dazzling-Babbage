class AddZakatFields < ActiveRecord::Migration[8.1]
  def change
    add_column :vehicles, :zakat_purpose, :string
    add_column :vehicles, :zakat_rental_income, :decimal, precision: 19, scale: 4
    add_column :properties, :zakat_purpose, :string
    add_column :properties, :zakat_rental_income, :decimal, precision: 19, scale: 4
    add_column :other_assets, :zakat_category, :string
    add_column :other_assets, :zakat_quantity, :decimal, precision: 19, scale: 4
    add_column :other_assets, :zakat_irrigation, :string

    create_table :zakat_security_purposes, id: :uuid do |t|
      t.references :account, null: false, foreign_key: true, type: :uuid
      t.references :security, null: false, foreign_key: true, type: :uuid
      t.string :purpose, null: false
      t.timestamps
    end
    add_index :zakat_security_purposes, %i[account_id security_id], unique: true
  end
end
