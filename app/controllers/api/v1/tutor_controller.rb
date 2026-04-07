module Api
  module V1
    class TutorController < ApplicationController
      before_action :authenticate_user!

      def create
        limiter = Ai::TutorRateLimiter.new(user: current_user).call
        return render json: { error: 'rate_limit_exceeded' }, status: :too_many_requests unless limiter[:allowed]

        lesson = params[:lesson_id].present? ? Lesson.find(params[:lesson_id]) : nil
        log = AiTutorLog.create!(
          user: current_user,
          lesson: lesson,
          prompt: tutor_params.fetch(:prompt),
          status: :pending
        )
        Ai::TutorRateLimiter.clear_cache!(user: current_user)

        Ai::TutorResponseJob.perform_later(log.id)

        render json: { log_id: log.id, status: log.status }, status: :accepted
      end

      def show
        log = current_user.ai_tutor_logs.find(params[:id])

        render json: tutor_log_payload(log)
      end

      def usage
        render json: Ai::TutorRateLimiter.new(user: current_user).call.slice(:used, :limit, :remaining, :resets_at)
      end

      def history
        page = [params.fetch(:page, 1).to_i, 1].max
        per_page = [[params.fetch(:per_page, 20).to_i, 1].max, 50].min
        logs = current_user.ai_tutor_logs.order(created_at: :desc).offset((page - 1) * per_page).limit(per_page)

        render json: {
          page: page,
          per_page: per_page,
          logs: logs.map { |log| tutor_log_payload(log) }
        }
      end

      private

      def tutor_params
        params.permit(:lesson_id, :prompt)
      end

      def tutor_log_payload(log)
        {
          id: log.id,
          lesson_id: log.lesson_id,
          prompt: log.prompt,
          response: log.response,
          tokens_used: log.tokens_used,
          status: log.status,
          created_at: log.created_at,
          completed_at: log.completed_at
        }
      end
    end
  end
end