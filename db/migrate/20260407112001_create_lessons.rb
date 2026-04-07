class CreateLessons < ActiveRecord::Migration[8.0]
  def change
    create_table :lessons do |t|
      t.references :module, null: false, foreign_key: { to_table: :course_modules }
      t.string :title, null: false
      t.text :body
      t.integer :position, null: false
      t.boolean :is_preview, null: false, default: false
      t.integer :due_offset_days

      t.timestamps
    end

    add_index :lessons, [:module_id, :position], unique: true
  end
end