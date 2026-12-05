class AddZakatGrazingAndHeadCounts < ActiveRecord::Migration[8.1]
  def up
    add_column :other_assets, :zakat_grazing_status, :string

    # One row per change of a herd entry. Kept after the entry is removed, so a
    # year that ended before a sale still shows what was held.
    create_table :zakat_head_counts, id: :uuid do |t|
      t.uuid :user_id, null: false
      t.uuid :other_asset_id, null: false
      t.string :category, null: false
      t.string :grazing_status
      t.date :counted_on, null: false
      t.integer :count, null: false
      t.timestamps
    end
    add_index :zakat_head_counts, %i[other_asset_id counted_on], unique: true
    add_index :zakat_head_counts, %i[user_id category]

    # What is held today, from the day it was held since.
    execute <<~SQL
      INSERT INTO zakat_head_counts (id, user_id, other_asset_id, category, counted_on, count, created_at, updated_at)
      SELECT gen_random_uuid(), a.owner_id, o.id, o.zakat_category, COALESCE(o.zakat_held_since, o.created_at::date),
             COALESCE(o.zakat_quantity, 0)::integer, NOW(), NOW()
      FROM other_assets o JOIN accounts a ON a.accountable_type = 'OtherAsset' AND a.accountable_id = o.id
      WHERE o.zakat_category IN ('camels', 'sheep', 'cows') AND a.owner_id IS NOT NULL
    SQL
  end

  def down
    drop_table :zakat_head_counts
    remove_column :other_assets, :zakat_grazing_status
  end
end
