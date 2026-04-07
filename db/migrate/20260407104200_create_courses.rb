class CreateCourses < ActiveRecord::Migration[8.0]
  def change
    create_table :courses do |t|
      t.string :title, null: false
      t.text :description, null: false
      t.text :outcome, null: false
      t.integer :target_goal, null: false
      t.integer :difficulty, null: false
      t.integer :duration_days, null: false
      t.boolean :published, null: false, default: false
      t.references :created_by, null: false, foreign_key: { to_table: :users }

      t.timestamps
    end

    add_index :courses, :published
    add_index :courses, :target_goal
    add_index :courses, :difficulty
  end
end