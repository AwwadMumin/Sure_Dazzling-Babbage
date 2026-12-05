class AddZakatDependantArchived < ActiveRecord::Migration[8.1]
  def change
    add_column :zakat_dependants, :archived, :boolean, default: false, null: false
  end
end
