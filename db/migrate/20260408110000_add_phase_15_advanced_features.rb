class AddPhase15AdvancedFeatures < ActiveRecord::Migration[8.0]
  def change
    add_reference :users, :managed_by, foreign_key: { to_table: :users }

    create_table :skill_profiles do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.jsonb :skill_data, null: false, default: {}
      t.integer :overall_level, null: false, default: 0

      t.timestamps
    end

    create_table :certificates do |t|
      t.references :user, null: false, foreign_key: true
      t.references :course, null: false, foreign_key: true
      t.datetime :issued_at
      t.string :certificate_uid, null: false
      t.string :verification_url
      t.string :provider, null: false
      t.string :provider_certificate_id
      t.integer :status, null: false, default: 0
      t.jsonb :metadata, null: false, default: {}

      t.timestamps
    end
    add_index :certificates, :certificate_uid, unique: true
    add_index :certificates, %i[user_id course_id], unique: true

    create_table :difficulty_adjustments do |t|
      t.references :user, null: false, foreign_key: true
      t.references :lesson, null: false, foreign_key: true
      t.string :original_difficulty, null: false
      t.string :adjusted_difficulty, null: false
      t.string :reason, null: false
      t.datetime :adjusted_at, null: false

      t.timestamps
    end

    create_table :vouchers do |t|
      t.references :course, null: false, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.string :code, null: false
      t.boolean :active, null: false, default: true
      t.integer :max_redemptions
      t.integer :redemptions_count, null: false, default: 0
      t.datetime :expires_at
      t.jsonb :metadata, null: false, default: {}

      t.timestamps
    end
    add_index :vouchers, :code, unique: true

    create_table :voucher_redemptions do |t|
      t.references :voucher, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :enrollment, null: false, foreign_key: true, index: { unique: true }
      t.datetime :redeemed_at, null: false

      t.timestamps
    end
    add_index :voucher_redemptions, %i[voucher_id user_id], unique: true
  end
end