class AddZakatHarvestedOn < ActiveRecord::Migration[8.1]
  def up
    add_column :other_assets, :zakat_harvested_on, :date
    add_column :zakat_kind_payments, :harvested_on, :date

    # Crops entered before the date was asked for: the day they were entered.
    execute "UPDATE other_assets SET zakat_harvested_on = created_at::date WHERE zakat_category = 'crops'"
    execute <<~SQL
      UPDATE zakat_kind_payments p SET harvested_on = o.zakat_harvested_on
      FROM accounts a JOIN other_assets o ON o.id = a.accountable_id
      WHERE p.kind = 'crop' AND a.id = p.account_id AND a.accountable_type = 'OtherAsset' AND o.zakat_quantity = p.quantity
    SQL
  end

  def down
    remove_column :other_assets, :zakat_harvested_on
    remove_column :zakat_kind_payments, :harvested_on
  end
end
