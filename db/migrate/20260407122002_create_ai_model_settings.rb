class CreateAiModelSettings < ActiveRecord::Migration[8.0]
  def change
    create_table :ai_model_settings do |t|
      t.integer :provider, null: false
      t.string :model_name, null: false
      t.string :base_url
      t.boolean :active, null: false, default: false
      t.integer :environment, null: false
      t.references :updated_by, null: false, foreign_key: { to_table: :users }

      t.timestamps
    end

    add_index :ai_model_settings,
              :environment,
              unique: true,
              where: 'active = true',
              name: 'index_ai_model_settings_on_active_environment'
  end
end