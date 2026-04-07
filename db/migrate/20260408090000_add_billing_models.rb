class AddBillingModels < ActiveRecord::Migration[8.0]
  def change
    create_table :subscriptions do |t|
      t.references :user, null: false, foreign_key: true
      t.integer :plan, null: false
      t.integer :status, null: false, default: 0
      t.string :provider, null: false
      t.string :provider_subscription_id
      t.datetime :current_period_start
      t.datetime :current_period_end
      t.datetime :canceled_at

      t.timestamps
    end
    add_index :subscriptions, :provider_subscription_id, unique: true
    add_index :subscriptions, %i[user_id status]

    create_table :payments do |t|
      t.references :user, null: false, foreign_key: true
      t.references :subscription, foreign_key: true
      t.integer :amount_cents, null: false
      t.string :currency, null: false, default: 'usd'
      t.integer :status, null: false, default: 0
      t.string :provider, null: false
      t.string :provider_payment_id
      t.datetime :paid_at

      t.timestamps
    end
    add_index :payments, :provider_payment_id, unique: true

    create_table :course_purchases do |t|
      t.references :user, null: false, foreign_key: true
      t.references :course, null: false, foreign_key: true
      t.integer :amount_cents
      t.string :provider, null: false
      t.string :provider_payment_id
      t.datetime :purchased_at

      t.timestamps
    end
    add_index :course_purchases, %i[user_id course_id], unique: true
    add_index :course_purchases, :provider_payment_id, unique: true

    create_table :payment_gateway_settings do |t|
      t.string :tenant_key, null: false, default: 'default'
      t.integer :provider, null: false
      t.boolean :active, null: false, default: false
      t.integer :environment, null: false
      t.string :public_key
      t.string :secret_key
      t.string :webhook_secret
      t.jsonb :metadata, null: false, default: {}
      t.references :updated_by, null: false, foreign_key: { to_table: :users }

      t.timestamps
    end
    add_index :payment_gateway_settings, %i[tenant_key environment active], unique: true, where: '(active = true)', name: 'index_payment_gateway_settings_on_active_scope'
    add_index :payment_gateway_settings, %i[tenant_key environment provider], unique: true, name: 'index_payment_gateway_settings_on_scope_and_provider'
  end
end