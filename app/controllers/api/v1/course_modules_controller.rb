module Api
  module V1
    class CourseModulesController < ApplicationController
      before_action :set_course
      before_action :set_course_module, only: %i[show update destroy]
      before_action :authenticate_user!, except: %i[index show]
      before_action :authorize_course_management!, except: %i[index show]

      def index
        authorize_curriculum_view!
        return if performed?

        render json: { modules: @course.course_modules.order(:position).map { |course_module| course_module_payload(course_module) } }
      end

      def show
        authorize_curriculum_view!
        return if performed?

        render json: { module: course_module_payload(@course_module, include_lessons: true) }
      end

      def create
        course_module = @course.course_modules.create!(course_module_params.merge(position: resolved_position))
        render json: { module: course_module_payload(course_module, include_lessons: true) }, status: :created
      end

      def update
        @course_module.update!(course_module_params)
        render json: { module: course_module_payload(@course_module, include_lessons: true) }, status: :ok
      end

      def destroy
        @course_module.destroy!
        head :no_content
      end

      def reorder
        reordered = Curriculum::Reorderer.new(scope: @course.course_modules, ordered_ids: reorder_params.fetch(:ordered_ids)).call
        render json: { modules: reordered.map { |course_module| course_module_payload(course_module) } }, status: :ok
      end

      private

      def set_course
        @course = Course.find(params[:course_id])
      end

      def set_course_module
        @course_module = @course.course_modules.find(params[:id])
      end

      def course_module_params
        params.require(:course_module).permit(:title, :description, :position)
      end

      def reorder_params
        params.permit(ordered_ids: [])
      end

      def resolved_position
        return course_module_params[:position] if course_module_params[:position].present?

        @course.course_modules.maximum(:position).to_i + 1
      end

      def authorize_course_management!
        return if current_user.can_manage_course?(@course)

        render_forbidden('You are not authorized to manage this course curriculum')
      end

      def authorize_curriculum_view!
        return if @course.published? || current_user&.can_manage_course?(@course)

        render_forbidden('You are not authorized to view this curriculum')
      end

      def course_module_payload(course_module, include_lessons: false)
        payload = {
          id: course_module.id,
          course_id: course_module.course_id,
          title: course_module.title,
          description: course_module.description,
          position: course_module.position
        }

        if include_lessons
          payload[:lessons] = course_module.lessons.order(:position).map do |lesson|
            {
              id: lesson.id,
              title: lesson.title,
              body: lesson.body,
              position: lesson.position,
              is_preview: lesson.is_preview,
              due_offset_days: lesson.due_offset_days
            }
          end
        end

        payload
      end
    end
  end
end