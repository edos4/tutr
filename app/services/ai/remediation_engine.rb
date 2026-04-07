require 'set'

module Ai
  class RemediationEngine
    @in_progress_keys = Set.new

    def self.version_for(error_count)
      error_count.to_i / RemediationConfig.threshold
    end

    def self.cache_key_for(user_id:, topic:, error_count:)
      "remediation:user:#{user_id}:topic:#{topic}:v#{version_for(error_count)}"
    end

    def self.in_progress_cache_key(user_id:, topic:)
      "remediation:in-progress:user:#{user_id}:topic:#{topic}"
    end

    def self.mark_in_progress(user_id:, topic:)
      key = in_progress_cache_key(user_id: user_id, topic: topic)
      @in_progress_keys.add(key)
      Rails.cache.write(key, true, expires_in: 10.minutes)
    end

    def self.clear_in_progress(user_id:, topic:)
      key = in_progress_cache_key(user_id: user_id, topic: topic)
      @in_progress_keys.delete(key)
      Rails.cache.delete(key)
    end

    def self.in_progress?(user_id:, topic:)
      key = in_progress_cache_key(user_id: user_id, topic: topic)
      @in_progress_keys.include?(key) || Rails.cache.exist?(key)
    end

    def initialize(user_id:, topic:, client: Ai::Client.new, model_resolver: Ai::ModelResolver.new(environment: Rails.env))
      @user_id = user_id
      @topic = topic
      @client = client
      @model_resolver = model_resolver
    end

    def call
      weakness = StudentWeakness.find_by(user_id: @user_id, topic: @topic)
      return nil if weakness.nil?

      version = self.class.version_for(weakness.error_count)
      return nil if version.zero?

      cache_key = self.class.cache_key_for(user_id: @user_id, topic: @topic, error_count: weakness.error_count)
      cached = AiContent.find_by(cache_key: cache_key, content_type: :remediation)
      return cached.body if cached.present?

      model_setting = @model_resolver.call
      prompt = build_prompt(weakness)
      response = @client.generate_curriculum(prompt: prompt, model_setting: model_setting)

      ai_content = AiContent.find_or_initialize_by(cache_key: cache_key)
      ai_content.update!(
        content_type: :remediation,
        body: response.fetch(:body),
        generated_at: Time.current,
        model_used: model_setting.model_name,
        tokens_used: response[:tokens_used],
        metadata: {
          user_id: @user_id,
          topic: @topic,
          error_count: weakness.error_count,
          version: version,
          lesson_context: lesson_context,
          raw_payload: response[:raw_payload]
        }
      )

      ai_content.body
    rescue Ai::Client::RequestFailedError, Ai::ModelResolver::MissingActiveModelError => error
      Rails.logger.error("RemediationEngine failed for user #{@user_id} topic #{@topic}: #{error.message}")
      nil
    end

    private

    def build_prompt(weakness)
      <<~PROMPT
        Create remediation content in JSON for this student weakness.
        Topic: #{@topic}
        Error count: #{weakness.error_count}
        Requested output keys: explanation, worked_examples, practice_questions.
        Requirements:
        - Use simpler language than the original lesson.
        - Provide 2 to 3 worked examples.
        - Provide 3 to 5 practice questions.
        - Return valid JSON only.

        Lesson context:
        #{lesson_context}
      PROMPT
    end

    def lesson_context
      @lesson_context ||= begin
        Question.includes(lesson: { course_module: :course })
                .where(topic: @topic)
                .order('lessons.id ASC')
                .limit(3)
                .map do |question|
          lesson = question.lesson
          course = lesson.course_module.course
          [
            "Course: #{course.title}",
            "Lesson: #{lesson.title}",
            "Question: #{question.body}",
            "Lesson body: #{lesson.body}"
          ].join(' | ')
        end.join("\n")
      end
    end
  end
end