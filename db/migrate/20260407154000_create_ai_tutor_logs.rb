class CreateAiTutorLogs < ActiveRecord::Migration[8.0]
  def change
    create_table :ai_tutor_logs do |t|
      t.references :user, null: false, foreign_key: true
      t.references :lesson, foreign_key: true
      t.text :prompt, null: false
      t.text :response
      t.integer :tokens_used
      t.integer :status, null: false, default: 0
      t.datetime :completed_at

      t.timestamps
    end
  end
end