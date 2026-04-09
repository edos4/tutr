require 'rails_helper'

RSpec.describe 'Admin course generation', type: :system do
  let(:admin) { create(:user, :admin, email: 'admin-system@tutr.test') }
  let(:teacher) { create(:user, :teacher) }
  let(:course) do
    create(
      :course,
      creator: teacher,
      title: 'Python Basic System Spec',
      outcome: 'Learn Python foundations',
      difficulty: :beginner,
      target_goal: :earn_income,
      generation_status: :pending
    )
  end

  it 'moves from generating to completed and shows generated draft content' do
    allow(Admin::GenerateCourseDraftJob).to receive(:generation_active?) do |course_id|
      Course.find(course_id).generating?
    end

    allow(Admin::GenerateCourseDraftJob).to receive(:perform_later) do |course_id, _user_id|
      Thread.new do
        sleep 1

        generated_course = Course.find(course_id)
        generated_module = generated_course.course_modules.create!(
          title: 'Generated Module',
          description: 'Generated module description',
          position: 1
        )
        generated_course.broadcast_editor_update!

        sleep 1

        generated_lesson = generated_module.lessons.create!(
          title: 'Generated Lesson',
          body: 'Generated lesson body',
          position: 1,
          is_preview: true,
          due_offset_days: 1
        )
        generated_course.broadcast_editor_update!

        sleep 1

        question = generated_lesson.questions.build(
          body: 'Generated question?',
          topic: 'Generated topic',
          explanation: 'Generated explanation',
          question_type: :mcq,
          position: 1
        )
        question.choices.build(body: 'Correct answer', is_correct: true)
        question.choices.build(body: 'Incorrect answer', is_correct: false)
        question.save!
        generated_course.update!(generation_status: :completed)
      end
    end

    sign_in_as(admin)
    visit edit_admin_course_path(course)
    click_button 'Generate AI Draft'

    expect(page).to have_text('Generating Course Outline')
    expect(page).to have_text('Mapping the course structure from the course content before lessons are written.')
    expect(page).to have_no_button('Generate AI Draft')

    expect(page).to have_field('Module Title', with: 'Generated Module', wait: 10)
    expect(page).to have_text('Generating Lesson Content', wait: 10)
    expect(page).to have_text('Modules are visible now. Lesson content is being generated and will appear module by module.', wait: 10)

    expect(page).to have_field('Lesson Title', with: 'Generated Lesson', wait: 10)
    expect(page).to have_text('Generating Exam Questions', wait: 10)
    expect(page).to have_text('Lesson content is ready. Exam questions are being generated and will appear lesson by lesson.', wait: 10)

    expect(page).to have_text('Generated question?', wait: 10)
    expect(page).to have_text('Completed', wait: 10)
    expect(page).to have_button('Generate AI Draft')
  end

  def sign_in_as(user)
    visit "/test_support/login/#{user.id}"
    expect(page).to have_current_path('/admin/dashboard', wait: 10)
  end

end