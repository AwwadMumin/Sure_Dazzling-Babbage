class AddZakatPlanning < ActiveRecord::Migration[8.1]
  def change
    # People without a login whose Zakat the user looks after. Accounts given
    # to them are judged as theirs, apart from the user's own.
    create_table :zakat_dependants, id: :uuid do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, type: :uuid
      t.string :name, null: false
      t.string :relation, null: false
      t.boolean :minor, null: false, default: false
      t.boolean :pays_fitr, null: false, default: true
      t.jsonb :tracking, null: false, default: {}
      t.timestamps
    end
    add_reference :accounts, :zakat_dependant, foreign_key: { on_delete: :nullify }, type: :uuid
    add_reference :zakat_cycles, :zakat_dependant, foreign_key: { on_delete: :cascade }, type: :uuid

    # Money given or planned as Zakat. `applied` is the part that has already
    # closed a year; the rest is credit towards the next one.
    create_table :zakat_payments, id: :uuid do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, type: :uuid
      t.references :zakat_dependant, foreign_key: { on_delete: :cascade }, type: :uuid
      t.string :status, null: false
      t.decimal :amount, precision: 19, scale: 4, null: false
      t.decimal :applied, precision: 19, scale: 4, null: false, default: 0
      t.string :currency, null: false
      t.date :planned_on
      t.date :paid_on
      t.string :recipient
      t.string :recipient_category
      t.string :payment_method, null: false, default: "money"
      t.string :note
      t.timestamps
      t.index %i[user_id status]
    end

    # The year of one kind of animal, as zakat_cycles is for money.
    add_column :other_assets, :zakat_held_since, :date
    create_table :zakat_herd_years, id: :uuid do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, type: :uuid
      t.string :category, null: false
      t.date :started_on, null: false
      t.date :ends_on, null: false
      t.date :anchor_on, null: false
      t.string :status, null: false, default: "active"
      t.integer :animal_count
      t.jsonb :due, null: false, default: {}
      t.jsonb :given, null: false, default: {}
      t.timestamps
      t.index %i[user_id category], unique: true, where: "status = 'active'", name: "index_zakat_herd_years_one_running"
    end
    add_reference :zakat_kind_payments, :zakat_herd_year, foreign_key: { on_delete: :nullify }, type: :uuid
    add_column :zakat_kind_payments, :recipient, :string
    add_column :zakat_kind_payments, :recipient_category, :string
    add_column :zakat_kind_payments, :note, :string
    add_column :zakat_kind_payments, :paid_value, :decimal, precision: 19, scale: 4

    # One person's Zakat al-Fitr for one Ramadan.
    create_table :zakat_fitr_payments, id: :uuid do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, type: :uuid
      t.string :person_key, null: false # "self" or a dependant's id, kept after the dependant is removed
      t.integer :hijri_year, null: false
      t.string :name, null: false
      t.string :staple, null: false
      t.decimal :kilos, precision: 8, scale: 3, null: false
      t.decimal :paid_value, precision: 19, scale: 4
      t.string :currency, null: false
      t.date :paid_on, null: false
      t.timestamps
      t.index %i[user_id hijri_year person_key], unique: true, name: "index_zakat_fitr_payments_one_per_person"
    end

    # Which reminders were sent, so each goes out once.
    create_table :zakat_reminders, id: :uuid do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, type: :uuid
      t.string :event_key, null: false
      t.date :event_on, null: false
      t.integer :days_before, null: false
      t.timestamps
      t.index %i[user_id event_key event_on days_before], unique: true, name: "index_zakat_reminders_once"
    end
  end
end
