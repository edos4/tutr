module Api
  module V1
    class LessonsController < ApplicationController
      before_action :set_course
      before_action :set_course_module
      before_action :set_lesson, only: %i[show update destroy]
      before_action :authenticate_user!, except: %i[index show]
      before_action :authorize_course_management!, except: %i[index show]

      def index
        authorize_curriculum_view!
        return if performed?

        render json: { lessons: @course_module.lessons.order(:position).map { |lesson| lesson_payload(lesson) } }
      end

      def show
        authorize_curriculum_view!
        return if performed?

        access_result = Enrollments::AccessChecker.new(user: current_user, lesson: @lesson).call
        return render_forbidden(access_result[:reason]) unless access_result[:accessible]

        render json: { lesson: lesson_payload(@lesson) }
      end

      def create
        lesson = Curriculum::LessonBuilder.new(course_module: @course_module, params: lesson_params).call
        render json: { lesson: lesson_payload(lesson) }, status: :created
      end

      def update
        @lesson.update!(lesson_params)
        render json: { lesson: lesson_payload(@lesson) }, status: :ok
      end

      def destroy
        @lesson.destroy!
        head :no_content
      end

      def reorder
        reordered = Curriculum::Reorderer.new(scope: @course_module.lessons, ordered_ids: reorder_params.fetch(:ordered_ids)).call
        render json: { lessons: reordered.map { |lesson| lesson_payload(lesson) } }, status: :ok
      end

      private

      def set_course
        @course = Course.find(params[:course_id])
      end

      def set_course_module
        @course_module = @course.course_modules.find(params[:module_id] || params[:course_module_id])
      end

      def set_lesson
        @lesson = @course_module.lessons.find(params[:id])
      end

      def lesson_params
        params.require(:lesson).permit(:title, :body, :position, :is_preview, :due_offset_days)
      end

      def reorder_params
        params.permit(ordered_ids: [])
      end

      def authorize_course_management!
        return if current_user.can_manage_course?(@course)

        render_forbidden('You are not authorized to manage this course curriculum')
      end

      def authorize_curriculum_view!
        return if @course.published? || current_user&.can_manage_course?(@course)

        render_forbidden('You are not authorized to view this curriculum')
      end

      def lesson_payload(lesson)
        {
          id: lesson.id,
          course_module_id: lesson.module_id,
          title: lesson.title,
          body: lesson.body,
          position: lesson.position,
          is_preview: lesson.is_preview,
          due_offset_days: lesson.due_offset_days
        }
      end
    end
  end
end