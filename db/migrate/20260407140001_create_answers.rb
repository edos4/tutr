class CreateAnswers < ActiveRecord::Migration[8.0]
  def change
    create_table :answers do |t|
      t.references :user, null: false, foreign_key: true
      t.references :question, null: false, foreign_key: true
      t.references :choice, foreign_key: true
      t.string :answer_text
      t.boolean :is_correct, null: false
      t.datetime :answered_at, null: false

      t.timestamps
    end

    add_index :answers, [:user_id, :question_id]
  end
end