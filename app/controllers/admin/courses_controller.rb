module Admin
  class CoursesController < BaseController
    before_action :set_course, only: %i[edit update destroy generate_draft publish editor_state]

    def index
      @courses = Course.includes(:creator, course_modules: { lessons: :questions }).order(updated_at: :desc, id: :desc)
      render :index
    end

    def new
      @course = Course.new(
        target_goal: :build_saas,
        difficulty: :beginner,
        duration_days: 30
      )
      render :new
    end

    def create
      @course = Courses::Creator.new(params: course_params.merge(published: false), creator: current_user).call
      redirect_to edit_admin_course_path(@course), notice: 'Course draft created. Generate an AI syllabus draft next.'
    rescue Courses::Creator::NotAuthorizedError
      render plain: 'Forbidden', status: :forbidden
    rescue ActiveRecord::RecordInvalid => error
      @course = error.record
      flash.now[:alert] = @course.errors.full_messages.to_sentence
      render :new, status: :unprocessable_content
    end

    def edit
      render :edit
    end

    def editor_state
      render turbo_stream: turbo_stream.replace(
        view_context.dom_id(@course, :editor_root),
        partial: 'admin/courses/editor_root',
        locals: { course: @course }
      )
    end

    def update
      ActiveRecord::Base.transaction do
        Courses::Updater.new(course: @course, params: course_params, actor: current_user).call
        Admin::CourseCurriculumUpdater.new(course: @course, params: curriculum_params).call
      end

      redirect_to edit_admin_course_path(@course), notice: 'Course draft updated.'
    rescue Courses::Updater::NotAuthorizedError
      render plain: 'Forbidden', status: :forbidden
    rescue ActiveRecord::RecordInvalid => error
      @course = error.record if error.record.is_a?(Course)
      flash.now[:alert] = error.record.errors.full_messages.to_sentence
      render :edit, status: :unprocessable_content
    end

    def generate_draft
      unless current_user.can_manage_course?(@course)
        return render plain: 'Forbidden', status: :forbidden
      end

      if @course.ai_draft_generating? && Admin::GenerateCourseDraftJob.generation_active?(@course.id)
        return redirect_to edit_admin_course_path(@course), notice: 'AI draft generation is already in progress.'
      end

      @course.update!(published: false, generation_status: :generating)
      Admin::GenerateCourseDraftJob.perform_later(@course.id, current_user.id)

      redirect_to edit_admin_course_path(@course), notice: 'AI draft generation started. This page will refresh while the draft is being built.'
    rescue StandardError => error
      redirect_to edit_admin_course_path(@course), alert: error.message
    end

    def publish
      Admin::CoursePublisher.new(course: @course, actor: current_user).call
      redirect_to admin_courses_path, notice: 'Course published. Students can now enroll.'
    rescue Admin::CoursePublisher::NotAuthorizedError
      render plain: 'Forbidden', status: :forbidden
    rescue Admin::CoursePublisher::ValidationError => error
      redirect_to edit_admin_course_path(@course), alert: error.message
    end

    def destroy
      @course.destroy!
      redirect_to admin_courses_path, notice: 'Course deleted.'
    rescue ActiveRecord::DeleteRestrictionError => error
      redirect_to admin_courses_path, alert: error.message
    end

    private

    def set_course
      @course = Course.for_editor(params[:id])
    end

    def course_params
      params.require(:course).permit(:title, :description, :course_content, :outcome, :target_goal, :difficulty, :duration_days)
    end

    def curriculum_params
      params.fetch(:course, ActionController::Parameters.new).permit(
        modules_attributes: [
          :id,
          :title,
          :description,
          lessons_attributes: [
            :id,
            :title,
            :body,
            :due_offset_days,
            questions_attributes: [
              :id,
              :body,
              :topic,
              :explanation,
              :question_type,
              choices_attributes: %i[id body is_correct],
              coding_question_attributes: %i[id prompt expected_output validation_type language]
            ]
          ]
        ]
      )
    end
  end
end