module Api
  module V1
    class LessonProgressesController < ApplicationController
      before_action :authenticate_user!
      before_action :set_lesson

      def update
        progress = current_user.lesson_progresses.find_or_initialize_by(lesson: @lesson)
        progress.started_at ||= Time.current
        progress.due_at ||= Progress::Initializer.due_at_for(Time.current, @lesson)
        progress.status = progress_params.fetch(:status)
        progress.completed_at = progress.completed? ? Time.current : nil
        progress.save!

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