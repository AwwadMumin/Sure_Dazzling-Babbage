class AddZakatStockSharesAndKindPayments < ActiveRecord::Migration[8.1]
  def change
    # A stock's purpose row must not stop its account or security from being deleted.
    remove_foreign_key :zakat_security_purposes, :accounts
    add_foreign_key :zakat_security_purposes, :accounts, on_delete: :cascade
    remove_foreign_key :zakat_security_purposes, :securities
    add_foreign_key :zakat_security_purposes, :securities, on_delete: :cascade

    # Long-term stock: the share of the market value that is the company's
    # zakatable assets, and whether the company pays Zakat on it already.
    add_column :zakat_security_purposes, :zakatable_percent, :decimal, precision: 7, scale: 4
    add_column :zakat_security_purposes, :company_pays, :boolean, default: false, null: false
    add_column :investments, :zakat_zakatable_percent, :decimal, precision: 7, scale: 4
    add_column :investments, :zakat_company_pays, :boolean, default: false, null: false

    # Zakat paid in kind, on livestock and crops. The account may be deleted later.
    create_table :zakat_kind_payments, id: :uuid do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, type: :uuid
      t.references :account, foreign_key: { on_delete: :nullify }, type: :uuid
      t.string :kind, null: false
      t.string :category, null: false
      t.string :name, null: false
      t.decimal :quantity, precision: 19, scale: 4, null: false
      t.string :irrigation
      t.jsonb :due, null: false, default: {}
      t.date :paid_on, null: false
      t.date :ends_on, null: false
      t.timestamps
    end
    add_index :zakat_kind_payments, %i[user_id kind category paid_on], name: "index_zakat_kind_payments_on_lookup"
  end
end
