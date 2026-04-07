class AddGenerationStatusToCourses < ActiveRecord::Migration[8.0]
  def change
    add_column :courses, :generation_status, :integer, null: false, default: 0
    add_index :courses, :generation_status
  end
end