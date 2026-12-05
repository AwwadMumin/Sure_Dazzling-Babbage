class CreateZakatMetalPrices < ActiveRecord::Migration[8.1]
  def change
    create_table :zakat_metal_prices, id: :uuid do |t|
      t.date :date, null: false
      t.string :metal, null: false
      t.decimal :price, precision: 19, scale: 6, null: false
      t.string :currency, null: false
      t.timestamps
    end

    add_index :zakat_metal_prices, %i[metal date], unique: true
  end
end
