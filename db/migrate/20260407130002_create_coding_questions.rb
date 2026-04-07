class CreateCodingQuestions < ActiveRecord::Migration[8.0]
  def change
    create_table :coding_questions do |t|
      t.references :lesson, null: false, foreign_key: true
      t.text :prompt, null: false
      t.text :expected_output, null: false
      t.integer :validation_type, null: false
      t.string :language, null: false, default: 'ruby'

      t.timestamps
    end
  end
end