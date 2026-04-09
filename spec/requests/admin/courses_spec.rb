RSpec.describe 'Admin Courses', type: :request do
  let(:admin) { create(:user, :admin) }
  let(:student) { create(:user, :student) }
  let(:teacher) { create(:user, :teacher) }
  let(:course) do
    create(
      :course,
      creator: teacher,
      title: 'Rails API Foundations',
      outcome: 'Build a production-ready Rails API',
      difficulty: :beginner,
      published: false
    )
  end

  describe 'GET /admin/courses' do
    it 'renders the course index for an admin' do
      course

      get '/admin/courses', headers: html_headers_for(admin)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Manage Courses')
      expect(response.body).to include('Rails API Foundations')
    end

    it 'forbids a student' do
      get '/admin/courses', headers: html_headers_for(student)

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe 'POST /admin/courses' do
    it 'creates an unpublished course draft' do
      expect do
        post '/admin/courses', params: {
          course: {
            title: 'Launch A Billing-Ready SaaS',
            description: 'A practical billing course for SaaS founders.',
            course_content: 'Start with billing concepts and end with a launchable SaaS.',
            outcome: 'Launch a billing-ready SaaS',
            target_goal: 'build_saas',
            difficulty: 'intermediate',
            duration_days: 28
          }
        }, headers: html_headers_for(admin)
      end.to change(Course, :count).by(1)

      created_course = Course.order(:id).last
      expect(response).to redirect_to(edit_admin_course_path(created_course))
      expect(created_course).not_to be_published
      expect(created_course.creator).to eq(admin)
    end
  end

  describe 'PATCH /admin/courses/:id' do
    it 'updates the course metadata and nested curriculum' do
      course_module = course.course_modules.create!(title: 'Module One', description: 'Old module', position: 1)
      lesson = course_module.lessons.create!(title: 'Lesson One', body: 'Old lesson body', position: 1, is_preview: true, due_offset_days: 1)
      question = lesson.questions.build(body: 'Old question?', topic: 'Old topic', explanation: 'Old explanation', question_type: :mcq, position: 1)
      question.choices.build(body: 'Old correct', is_correct: true)
      question.choices.build(body: 'Old incorrect', is_correct: false)
      question.save!
      correct_choice = question.choices.find_by!(is_correct: true)
      incorrect_choice = question.choices.find_by!(is_correct: false)

      patch "/admin/courses/#{course.id}", params: {
        course: {
          title: 'Updated Rails API Foundations',
          description: 'Updated description',
          course_content: 'Updated syllabus requirements',
          outcome: 'Updated outcome',
          target_goal: 'build_saas',
          difficulty: 'advanced',
          duration_days: 35,
          modules_attributes: {
            '0' => {
              id: course_module.id,
              title: 'Updated Module One',
              description: 'Updated module',
              lessons_attributes: {
                '0' => {
                  id: lesson.id,
                  title: 'Updated Lesson One',
                  body: 'Updated lesson body',
                  due_offset_days: 3,
                  questions_attributes: {
                    '0' => {
                      id: question.id,
                      body: 'Updated question?',
                      topic: 'Ruby APIs',
                      explanation: 'Updated explanation',
                      question_type: 'mcq',
                      choices_attributes: {
                        '0' => { id: correct_choice.id, body: 'Updated correct', is_correct: '1' },
                        '1' => { id: incorrect_choice.id, body: 'Updated incorrect', is_correct: '0' }
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }, headers: html_headers_for(admin)

      expect(response).to redirect_to(edit_admin_course_path(course))
      expect(course.reload.title).to eq('Updated Rails API Foundations')
      expect(course.difficulty).to eq('advanced')
      expect(course_module.reload.title).to eq('Updated Module One')
      expect(lesson.reload.title).to eq('Updated Lesson One')
      expect(question.reload.body).to eq('Updated question?')
      expect(correct_choice.reload.body).to eq('Updated correct')
      expect(correct_choice.reload.is_correct).to be(true)
      expect(incorrect_choice.reload.is_correct).to be(false)
    end

    it 're-renders the edit page when a nested curriculum record is invalid' do
      course_module = course.course_modules.create!(title: 'Module One', description: 'Old module', position: 1)

      allow_any_instance_of(Admin::CourseCurriculumUpdater).to receive(:call) do
        course_module.errors.add(:title, "can't be blank")
        raise ActiveRecord::RecordInvalid.new(course_module)
      end

      patch "/admin/courses/#{course.id}", params: {
        course: {
          title: 'Updated Rails API Foundations',
          description: 'Updated description',
          course_content: 'Updated syllabus requirements',
          outcome: 'Updated outcome',
          target_goal: 'build_saas',
          difficulty: 'advanced',
          duration_days: 35
        }
      }, headers: html_headers_for(admin)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("editor_root_course_#{course.id}")
      expect(response.body).to include('Title can&#39;t be blank')
    end
  end

  describe 'POST /admin/courses/:id/generate_draft' do
    it 'enqueues background draft generation' do
      expect do
        post "/admin/courses/#{course.id}/generate_draft", headers: html_headers_for(admin)
      end.to have_enqueued_job(Admin::GenerateCourseDraftJob).with(course.id, admin.id).on_queue('default')

      expect(course.reload.generation_status).to eq('generating')
      expect(response).to redirect_to(edit_admin_course_path(course))
    end

    it 'blocks duplicate generation while the lock is active' do
      course.update!(generation_status: :generating)
      allow(Admin::GenerateCourseDraftJob).to receive(:generation_active?).with(course.id).and_return(true)

      expect do
        post "/admin/courses/#{course.id}/generate_draft", headers: html_headers_for(admin)
      end.not_to have_enqueued_job(Admin::GenerateCourseDraftJob)

      expect(response).to redirect_to(edit_admin_course_path(course))
    end

    it 'allows retrying generation when the status is stale and no lock is active' do
      course.update!(generation_status: :generating)
      allow(Admin::GenerateCourseDraftJob).to receive(:generation_active?).with(course.id).and_return(false)

      expect do
        post "/admin/courses/#{course.id}/generate_draft", headers: html_headers_for(admin)
      end.to have_enqueued_job(Admin::GenerateCourseDraftJob).with(course.id, admin.id).on_queue('default')

      expect(response).to redirect_to(edit_admin_course_path(course))
    end
  end

  describe 'GET /admin/courses/:id/edit' do
    it 'redirects unauthenticated requests to the homepage' do
      get "/admin/courses/#{course.id}/edit"

      expect(response).to redirect_to(root_path)
    end

    it 'shows the running indicator and turbo stream subscription while ai draft generation is in progress' do
      course.update!(generation_status: :generating)
      allow(Admin::GenerateCourseDraftJob).to receive(:generation_active?).with(course.id).and_return(true)

      get "/admin/courses/#{course.id}/edit", headers: html_headers_for(admin)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Generating Course Outline')
      expect(response.body).to include('Mapping the course structure from the course content before lessons are written.')
      expect(response.body).to include('turbo-cable-stream-source')
      expect(response.body).to include("editor_root_course_#{course.id}")
      expect(response.body).to include("data-course-editor-poll-url=\"/admin/courses/#{course.id}/editor_state\"")
      expect(response.body).to include('data-course-editor-generating="true"')
    end

    it 'renders indexed nested input names for curriculum fields' do
      course_module = course.course_modules.create!(title: 'Module One', description: 'Module description', position: 1)
      lesson = course_module.lessons.create!(title: 'Lesson One', body: 'Lesson body', position: 1, is_preview: true, due_offset_days: 1)
      question = lesson.questions.build(body: 'Question body?', topic: 'Topic', explanation: 'Because', question_type: :mcq, position: 1)
      question.choices.build(body: 'Correct', is_correct: true)
      question.choices.build(body: 'Incorrect', is_correct: false)
      question.save!

      get "/admin/courses/#{course.id}/edit", headers: html_headers_for(admin)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('name="course[modules_attributes][0][id]"')
      expect(response.body).to include('name="course[modules_attributes][0][lessons_attributes][0][id]"')
      expect(response.body).to include('name="course[modules_attributes][0][lessons_attributes][0][questions_attributes][0][id]"')
      expect(response.body).to include('name="course[modules_attributes][0][lessons_attributes][0][questions_attributes][0][choices_attributes][0][id]"')
    end

    it 'keeps polling during retry gaps while the course status is still generating' do
      course.update!(generation_status: :generating)
      allow(Admin::GenerateCourseDraftJob).to receive(:generation_active?).with(course.id).and_return(false)

      get "/admin/courses/#{course.id}/edit", headers: html_headers_for(admin)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Generating Course Outline')
      expect(response.body).to include('data-course-editor-generating="true"')
      expect(response.body).not_to include('>Generate AI Draft<')
    end
  end

  describe 'GET /admin/courses/:id/editor_state' do
    it 'returns the editor replacement stream for polling clients' do
      get "/admin/courses/#{course.id}/editor_state", headers: html_headers_for(admin).merge('ACCEPT' => 'text/vnd.turbo-stream.html')

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq(Mime[:turbo_stream].to_s)
      expect(response.body).to include("turbo-stream action=\"replace\" target=\"editor_root_course_#{course.id}\"")
    end
  end

  describe 'PATCH /admin/courses/:id/publish' do
    it 'publishes a complete draft' do
      course_module = course.course_modules.create!(title: 'Module One', description: 'Module description', position: 1)
      lesson = course_module.lessons.create!(title: 'Lesson One', body: 'Lesson body', position: 1, is_preview: true, due_offset_days: 1)
      question = lesson.questions.build(body: 'Question body?', topic: 'Topic', explanation: 'Because', question_type: :mcq, position: 1)
      question.choices.build(body: 'Correct', is_correct: true)
      question.choices.build(body: 'Incorrect', is_correct: false)
      question.save!

      patch "/admin/courses/#{course.id}/publish", headers: html_headers_for(admin)

      expect(response).to redirect_to(admin_courses_path)
      expect(course.reload).to be_published
    end
  end

  describe 'DELETE /admin/courses/:id' do
    it 'deletes the course draft' do
      course

      expect do
        delete "/admin/courses/#{course.id}", headers: html_headers_for(admin)
      end.to change(Course, :count).by(-1)

      expect(response).to redirect_to(admin_courses_path)
    end
  end

  def html_headers_for(user)
    token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)

    {
      'ACCEPT' => 'text/html',
      'Authorization' => "Bearer #{token}"
    }
  end
end