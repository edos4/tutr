class CreateEnrollments < ActiveRecord::Migration[8.0]
  def change
    create_table :enrollments do |t|
      t.references :user, null: false, foreign_key: true
      t.references :course, null: false, foreign_key: true
      t.integer :goal, null: false
      t.datetime :enrolled_at, null: false
      t.integer :status, null: false, default: 0
      t.boolean :paid, null: false, default: false

      t.timestamps
    end

    add_index :enrollments, [:user_id, :course_id], unique: true
  end
end