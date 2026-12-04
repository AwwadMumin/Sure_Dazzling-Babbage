class CreateZakatCycles < ActiveRecord::Migration[8.1]
  def change
    create_table :zakat_cycles, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.date :started_on, null: false
      t.date :ends_on, null: false
      t.string :calendar, null: false
      t.string :madhhab
      t.string :status, null: false, default: "active"
      t.date :matured_on
      t.decimal :matured_net, precision: 19, scale: 4
      t.date :paid_on
      t.decimal :paid_amount, precision: 19, scale: 4
      t.decimal :paid_net, precision: 19, scale: 4
      t.string :currency
      t.jsonb :snapshot, null: false, default: {}
      t.timestamps
    end
    add_index :zakat_cycles, %i[user_id status]
  end
end
