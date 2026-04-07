module Ai
  class ModelResolver
    class MissingActiveModelError < StandardError; end

    def initialize(environment: Rails.env, fallback_enabled: nil)
      @environment = environment.to_s
      @fallback_enabled = fallback_enabled
    end

    def call
      setting = AiModelSetting.active.find_by(environment: resolved_environment)
      return setting if setting.present?
      return development_fallback if use_development_fallback?

      raise MissingActiveModelError, "No active AI model configured for #{@environment}"
    end

    private

    def resolved_environment
      AiModelSetting.environments.fetch(@environment)
    end

    def use_development_fallback?
      @environment == 'development' && fallback_enabled?
    end

    def fallback_enabled?
      return @fallback_enabled unless @fallback_enabled.nil?

      ENV['OLLAMA_BASE_URL'].present? || ENV['OLLAMA_ENABLED'] == 'true'
    end

    def development_fallback
      AiModelSetting.new(
        provider: :ollama,
        model_name: ENV.fetch('OLLAMA_MODEL', 'gemma4:e4b'),
        base_url: ENV.fetch('OLLAMA_BASE_URL', 'http://127.0.0.1:11434'),
        active: true,
        environment: :development
      )
    end
  end
end