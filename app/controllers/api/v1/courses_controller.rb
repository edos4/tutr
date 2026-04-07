module Api
  module V1
    class CoursesController < ApplicationController
      before_action :authenticate_user!, except: %i[index show]
      before_action :set_course, only: %i[show update destroy]

      def index
        render json: { courses: Course.published.order(:id).map { |course| course_payload(course) } }
      end

      def show
        unless @course.published? || current_user&.can_manage_course?(@course)
          return render_forbidden('You are not authorized to view this course')
        end

        render json: { course: course_payload(@course, include_creator: true) }
      end

      def create
        course = Courses::Creator.new(params: course_params, creator: current_user).call
        render json: { course: course_payload(course, include_creator: true) }, status: :created
      rescue Courses::Creator::NotAuthorizedError => error
        render_forbidden(error.message)
      end

      def update
        course = Courses::Updater.new(course: @course, params: course_params, actor: current_user).call
        render json: { course: course_payload(course, include_creator: true) }, status: :ok
      rescue Courses::Updater::NotAuthorizedError => error
        render_forbidden(error.message)
      end

      def destroy
        unless current_user.can_manage_course?(@course)
          return render_forbidden('You are not authorized to manage this course')
        end

        @course.destroy!
        head :no_content
      end

      private

      def set_course
        @course = Course.find(params[:id])
      end

      def course_params
        params.require(:course).permit(:title, :description, :outcome, :target_goal, :difficulty, :duration_days, :published)
      end

      def course_payload(course, include_creator: false)
        payload = {
          id: course.id,
          title: course.title,
          description: course.description,
          outcome: course.outcome,
          target_goal: course.target_goal,
          difficulty: course.difficulty,
          duration_days: course.duration_days,
          published: course.published
        }

        if include_creator
          payload[:creator] = {
            id: course.creator.id,
            email: course.creator.email,
            role: course.creator.role
          }
        end

        payload
      end
    end
  end
end