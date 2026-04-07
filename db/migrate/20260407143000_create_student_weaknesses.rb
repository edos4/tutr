class CreateStudentWeaknesses < ActiveRecord::Migration[8.0]
  def change
    create_table :student_weaknesses do |t|
      t.references :user, null: false, foreign_key: true
      t.string :topic, null: false
      t.integer :error_count, null: false, default: 0
      t.datetime :last_triggered_at

      t.timestamps
    end

    add_index :student_weaknesses, [:user_id, :topic], unique: true
  end
end