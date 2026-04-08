module Api
  module V1
    class LessonProgressesController < ApplicationController
      before_action :authenticate_user!
      before_action :set_lesson

      def update
        access_result = Enrollments::AccessChecker.new(user: current_user, lesson: @lesson).call
        return render_forbidden(access_result[:reason]) unless access_result[:accessible]

        progress = Progress::StatusUpdater.new(
          user: current_user,
          lesson: @lesson,
          status: progress_params.fetch(:status)
        ).call

        render json: { progress: progress_payload(progress) }, status: :ok
      end

      private

      def set_lesson
        @lesson = Lesson.find(params[:lesson_id])
      end

      def progress_params
        params.require(:progress).permit(:status)
      end

      def progress_payload(progress)
        {
          lesson_id: progress.lesson_id,
          status: progress.status,
          due_at: progress.due_at,
          completed_at: progress.completed_at
        }
      end
    end
  end
end