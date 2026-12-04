class AddZakatPurposeToInvestments < ActiveRecord::Migration[8.1]
  def change
    add_column :investments, :zakat_purpose, :string, default: "long_term", null: false
  end
end
