module Ai
  class TutorService
    SYSTEM_PROMPT = 'You are a programming tutor. Answer concisely. Do not give full solutions - guide the student.'.freeze

    def initialize(user:, lesson:, prompt_text:, log: nil, client: Ai::Client.new, model_resolver: Ai::ModelResolver.new(environment: Rails.env))
      @user = user
      @lesson = lesson
      @prompt_text = prompt_text
      @log = log
      @client = client
      @model_resolver = model_resolver
    end

    def call
      limiter = Ai::TutorRateLimiter.new(user: @user).call
      return { error: 'rate_limit_exceeded' } unless limiter[:allowed]

      model_setting = @model_resolver.call
      response = @client.generate_content(
        prompt: build_prompt,
        model_setting: model_setting,
        system_prompt: SYSTEM_PROMPT,
        json_response: false
      )

      tutor_log = @log || AiTutorLog.new(user: @user, lesson: @lesson, prompt: @prompt_text, status: :pending)
      tutor_log.update!(
        response: response.fetch(:body),
        tokens_used: response[:tokens_used],
        status: :completed,
        completed_at: Time.current
      )
      @user.increment!(:ai_credits_used)
      Ai::TutorRateLimiter.clear_cache!(user: @user)
      tutor_log
    rescue Ai::Client::RequestFailedError, Ai::ModelResolver::MissingActiveModelError => error
      @log&.update!(status: :failed, completed_at: Time.current)
      Rails.logger.error("TutorService failed for user #{@user.id}: #{error.message}")
      @log || { error: 'failed' }
    end

    private

    def build_prompt
      weakness_topics = @user.student_weaknesses.order(error_count: :desc, last_triggered_at: :desc).limit(5).pluck(:topic)

      [
        "Student prompt: #{@prompt_text}",
        (@lesson.present? ? "Lesson title: #{@lesson.title}\nLesson body: #{@lesson.body}" : nil),
        (weakness_topics.any? ? "Recent weakness topics: #{weakness_topics.join(', ')}" : nil)
      ].compact.join("\n\n")
    end
  end
end