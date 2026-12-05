class AddZakatDependantAdultSince < ActiveRecord::Migration[8.1]
  def change
    add_column :zakat_dependants, :adult_since, :date
  end
end
