class CreateQuestions < ActiveRecord::Migration[8.0]
  def change
    create_table :questions do |t|
      t.references :lesson, null: false, foreign_key: true
      t.text :body, null: false
      t.integer :question_type, null: false
      t.string :topic, null: false
      t.integer :position
      t.text :explanation

      t.timestamps
    end

    add_index :questions, :topic
  end
end