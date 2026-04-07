module Ai
  class Client
    SYSTEM_PROMPT = 'You are a curriculum designer for an outcome-driven programming platform.'.freeze
    MAX_RETRIES = 3

    class RequestFailedError < StandardError; end

    def initialize(connection_builder: nil)
      @connection_builder = connection_builder || method(:default_connection)
    end

    def generate_curriculum(prompt:, model_setting:)
      generate_content(
        prompt: prompt,
        model_setting: model_setting,
        system_prompt: SYSTEM_PROMPT,
        json_response: true
      )
    end

    def generate_content(prompt:, model_setting:, system_prompt:, json_response: false)
      attempt = 0

      begin
        attempt += 1
        response = dispatch_request(
          prompt: prompt,
          model_setting: model_setting,
          system_prompt: system_prompt,
          json_response: json_response
        )

        raise RequestFailedError, "AI request failed with status #{response.status}" if response.status.to_i >= 500
        raise RequestFailedError, "AI request failed with status #{response.status}" unless response.success?

        parse_response(response, model_setting.provider)
      rescue Faraday::Error => error
        raise RequestFailedError, error.message if attempt >= MAX_RETRIES

        sleep(0.1 * (2**(attempt - 1)))
        retry
      rescue RequestFailedError => error
        raise error if attempt >= MAX_RETRIES

        sleep(0.1 * (2**(attempt - 1)))
        retry
      end
    end

    private

    def dispatch_request(prompt:, model_setting:, system_prompt:, json_response:)
      connection = @connection_builder.call(model_setting)

      case model_setting.provider.to_sym
      when :openai
        connection.post('/v1/chat/completions', openai_payload(prompt, model_setting, system_prompt: system_prompt, json_response: json_response))
      when :ollama
        connection.post('/api/generate', ollama_payload(prompt, model_setting, system_prompt: system_prompt, json_response: json_response))
      else
        raise RequestFailedError, "Unsupported provider: #{model_setting.provider}"
      end
    end

    def parse_response(response, provider)
      payload = JSON.parse(response.body)

      case provider.to_sym
      when :openai
        {
          body: payload.dig('choices', 0, 'message', 'content'),
          tokens_used: payload.dig('usage', 'total_tokens'),
          raw_payload: payload
        }
      when :ollama
        {
          body: payload['response'],
          tokens_used: payload['eval_count'].to_i + payload['prompt_eval_count'].to_i,
          raw_payload: payload
        }
      else
        raise RequestFailedError, "Unsupported provider: #{provider}"
      end
    rescue JSON::ParserError => error
      raise RequestFailedError, "Unable to parse AI response: #{error.message}"
    end

    def default_connection(model_setting)
      Faraday.new(url: normalized_base_url(model_setting), headers: headers_for(model_setting)) do |faraday|
        faraday.request :json
        faraday.adapter Faraday.default_adapter
      end
    end

    def normalized_base_url(model_setting)
      return model_setting.base_url if model_setting.base_url.present?

      model_setting.openai? ? 'https://api.openai.com' : 'http://127.0.0.1:11434'
    end

    def headers_for(model_setting)
      headers = { 'Content-Type' => 'application/json' }
      return headers unless model_setting.openai?

      headers.merge('Authorization' => "Bearer #{ENV.fetch('OPENAI_API_KEY', 'test-openai-key')}")
    end

    def openai_payload(prompt, model_setting, system_prompt:, json_response:)
      payload = {
        model: model_setting.model_name,
        messages: [
          { role: 'system', content: system_prompt },
          { role: 'user', content: prompt }
        ]
      }

      payload[:response_format] = { type: 'json_object' } if json_response
      payload
    end

    def ollama_payload(prompt, model_setting, system_prompt:, json_response:)
      payload = {
        model: model_setting.model_name,
        prompt: [system_prompt, prompt].join("\n\n"),
        stream: false
      }

      payload[:format] = 'json' if json_response
      payload
    end
  end
end