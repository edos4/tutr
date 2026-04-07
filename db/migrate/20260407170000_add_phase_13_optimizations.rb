class AddPhase13Optimizations < ActiveRecord::Migration[8.0]
  def up
    add_column :courses, :enrollments_count, :integer, null: false, default: 0
    add_column :lessons, :questions_count, :integer, null: false, default: 0

    add_index :lesson_progresses, %i[user_id status]
    add_index :student_weaknesses, %i[user_id error_count]
    add_index :ai_tutor_logs, %i[user_id created_at]
    add_index :enrollments, %i[user_id status]

    execute <<~SQL
      UPDATE courses
      SET enrollments_count = COALESCE(enrollment_totals.count, 0)
      FROM (
        SELECT course_id, COUNT(*) AS count
        FROM enrollments
        GROUP BY course_id
      ) AS enrollment_totals
      WHERE courses.id = enrollment_totals.course_id
    SQL

    execute <<~SQL
      UPDATE lessons
      SET questions_count = COALESCE(question_totals.count, 0)
      FROM (
        SELECT lesson_id, COUNT(*) AS count
        FROM questions
        GROUP BY lesson_id
      ) AS question_totals
      WHERE lessons.id = question_totals.lesson_id
    SQL
  end

  def down
    remove_index :enrollments, column: %i[user_id status]
    remove_index :ai_tutor_logs, column: %i[user_id created_at]
    remove_index :student_weaknesses, column: %i[user_id error_count]
    remove_index :lesson_progresses, column: %i[user_id status]

    remove_column :lessons, :questions_count
    remove_column :courses, :enrollments_count
  end
end