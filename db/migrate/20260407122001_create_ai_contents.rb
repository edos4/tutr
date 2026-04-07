class CreateAiContents < ActiveRecord::Migration[8.0]
  def change
    create_table :ai_contents do |t|
      t.string :cache_key, null: false
      t.integer :content_type, null: false
      t.text :body, null: false
      t.datetime :generated_at
      t.string :model_used
      t.integer :tokens_used
      t.jsonb :metadata, null: false, default: {}

      t.timestamps
    end

    add_index :ai_contents, :cache_key, unique: true
  end
end