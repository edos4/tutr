class AddCourseContentToCourses < ActiveRecord::Migration[8.0]
  def up
    add_column :courses, :course_content, :text

    execute <<~SQL
      UPDATE courses
      SET course_content = description
      WHERE course_content IS NULL
    SQL

    change_column_null :courses, :course_content, false
  end

  def down
    remove_column :courses, :course_content
  end
end
