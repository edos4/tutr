class CreateCourseModules < ActiveRecord::Migration[8.0]
  def change
    create_table :course_modules do |t|
      t.references :course, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.integer :position, null: false

      t.timestamps
    end

    add_index :course_modules, [:course_id, :position], unique: true
  end
end