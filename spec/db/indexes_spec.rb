RSpec.describe 'Database indexes' do
  it 'has the required composite indexes for optimization-sensitive tables' do
    lesson_progress_indexes = ActiveRecord::Base.connection.indexes(:lesson_progresses).map(&:columns)
    answer_indexes = ActiveRecord::Base.connection.indexes(:answers).map(&:columns)
    weakness_indexes = ActiveRecord::Base.connection.indexes(:student_weaknesses).map(&:columns)
    tutor_log_indexes = ActiveRecord::Base.connection.indexes(:ai_tutor_logs).map(&:columns)
    enrollment_indexes = ActiveRecord::Base.connection.indexes(:enrollments).map(&:columns)

    expect(lesson_progress_indexes).to include(%w[user_id status])
    expect(answer_indexes).to include(%w[user_id question_id])
    expect(weakness_indexes).to include(%w[user_id error_count])
    expect(tutor_log_indexes).to include(%w[user_id created_at])
    expect(enrollment_indexes).to include(%w[user_id status])
  end
end