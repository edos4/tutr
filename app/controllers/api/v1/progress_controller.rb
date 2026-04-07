module Api
  module V1
    class ProgressController < ApplicationController
      before_action :authenticate_user!
      before_action :set_course

      def show
        percentage = Progress::CompletionCalculator.new(user: current_user, course: @course).call
        progresses = current_user.lesson_progresses.includes(:lesson).where(lesson: @course.lessons).order('lessons.position ASC')

        render json: {
          progress_percentage: percentage,
          lessons: progresses.map do |progress|
            {
              id: progress.lesson.id,
              title: progress.lesson.title,
              status: progress.status,
              due_at: progress.due_at,
              completed_at: progress.completed_at
            }
          end
        }
      end

      private

      def set_course
        @course = Course.find(params[:id])
      end
    end
  end
end