class AddZakatIntention < ActiveRecord::Migration[8.1]
  def change
    %i[zakat_payments zakat_kind_payments zakat_fitr_payments].each do |table|
      add_column table, :intention, :boolean, default: false, null: false
    end
  end
end
