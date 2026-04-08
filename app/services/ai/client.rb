require 'net/http'
require 'uri'

module Ai
  class Client
    SYSTEM_PROMPT = 'You are a curriculum designer for an outcome-driven programming platform.'.freeze
    MAX_RETRIES = 3
    REQUEST_TIMEOUT = ENV.fetch('AI_HTTP_TIMEOUT_SECONDS', 600).to_i
    OPEN_TIMEOUT = ENV.fetch('AI_HTTP_OPEN_TIMEOUT_SECONDS', 10).to_i

    class RequestFailedError < StandardError; end

    def initialize(connection_builder: nil, stream_requester: nil)
      @connection_builder = connection_builder || method(:default_connection)
      @stream_requester = stream_requester || method(:default_stream_request)
    end

    def generate_curriculum(prompt:, model_setting:)
      generate_content(
        prompt: prompt,
        model_setting: model_setting,
        system_prompt: SYSTEM_PROMPT,
        json_response: true
      )
    end

    def stream_curriculum(prompt:, model_setting:)
      stream_content(
        prompt: prompt,
        model_setting: model_setting,
        system_prompt: SYSTEM_PROMPT,
        json_response: true
      ) do |text_chunk|
        yield text_chunk if block_given?
      end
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

    def stream_content(prompt:, model_setting:, system_prompt:, json_response: false)
      attempt = 0
      chunks_received = false

      begin
        attempt += 1
        chunks_received = false

        @stream_requester.call(
          prompt: prompt,
          model_setting: model_setting,
          system_prompt: system_prompt,
          json_response: json_response,
          on_text_chunk: lambda do |text_chunk|
            next if text_chunk.blank?

            chunks_received = true
            yield text_chunk if block_given?
          end
        )
      rescue JSON::ParserError => error
        raise RequestFailedError, "Unable to parse streamed AI response: #{error.message}"
      rescue Errno::ECONNREFUSED, IOError, RequestFailedError, SocketError, SystemCallError, Timeout::Error => error
        raise RequestFailedError, error.message if chunks_received || attempt >= MAX_RETRIES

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
        faraday.options.timeout = REQUEST_TIMEOUT
        faraday.options.open_timeout = OPEN_TIMEOUT
        faraday.adapter Faraday.default_adapter
      end
    end

    def default_stream_request(prompt:, model_setting:, system_prompt:, json_response:, on_text_chunk:)
      uri = URI.parse("#{normalized_base_url(model_setting)}#{stream_path_for(model_setting)}")
      request = Net::HTTP::Post.new(uri, stream_headers_for(model_setting))
      request.body = stream_payload(prompt, model_setting, system_prompt: system_prompt, json_response: json_response).to_json
      result = nil

      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == 'https', open_timeout: OPEN_TIMEOUT, read_timeout: REQUEST_TIMEOUT) do |http|
        http.request(request) do |response|
          validate_stream_response!(response)
          result = consume_stream_response(response, model_setting.provider, on_text_chunk)
        end
      end

      result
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

    def stream_headers_for(model_setting)
      headers = headers_for(model_setting)
      return headers unless model_setting.openai?

      headers.merge('Accept' => 'text/event-stream')
    end

    def stream_path_for(model_setting)
      model_setting.openai? ? '/v1/chat/completions' : '/api/generate'
    end

    def stream_payload(prompt, model_setting, system_prompt:, json_response:)
      case model_setting.provider.to_sym
      when :openai
        openai_payload(prompt, model_setting, system_prompt: system_prompt, json_response: json_response, stream: true)
      when :ollama
        ollama_payload(prompt, model_setting, system_prompt: system_prompt, json_response: json_response, stream: true)
      else
        raise RequestFailedError, "Unsupported provider: #{model_setting.provider}"
      end
    end

    def validate_stream_response!(response)
      status = response.code.to_i
      return if status < 500 && response.is_a?(Net::HTTPSuccess)

      raise RequestFailedError, "AI request failed with status #{status}"
    end

    def consume_stream_response(response, provider, on_text_chunk)
      buffer = +''
      full_text = +''
      final_payload = nil
      chunk_count = 0

      response.read_body do |chunk|
        buffer << chunk
        buffer = consume_complete_lines(buffer) do |line|
          payload, text_chunk = parse_stream_line(line, provider)
          next if payload.nil?

          chunk_count += 1
          final_payload = payload

          next if text_chunk.blank?

          full_text << text_chunk
          on_text_chunk.call(text_chunk)
        end
      end

      unless buffer.strip.empty?
        payload, text_chunk = parse_stream_line(buffer, provider)
        if payload.present?
          chunk_count += 1
          final_payload = payload

          unless text_chunk.blank?
            full_text << text_chunk
            on_text_chunk.call(text_chunk)
          end
        end
      end

      {
        body: full_text,
        tokens_used: extract_stream_tokens(final_payload, provider),
        raw_payload: stream_metadata(final_payload, chunk_count, provider)
      }
    end

    def consume_complete_lines(buffer)
      while (newline_index = buffer.index("\n"))
        line = buffer.slice!(0, newline_index)
        buffer.slice!(0)
        yield line
      end

      buffer
    end

    def parse_stream_line(line, provider)
      case provider.to_sym
      when :openai
        parse_openai_stream_line(line)
      when :ollama
        parse_ollama_stream_line(line)
      else
        raise RequestFailedError, "Unsupported provider: #{provider}"
      end
    end

    def parse_openai_stream_line(line)
      stripped = line.to_s.strip
      return if stripped.empty? || !stripped.start_with?('data:')

      data = stripped.delete_prefix('data:').strip
      return if data.empty? || data == '[DONE]'

      payload = JSON.parse(data)
      [payload, payload.dig('choices', 0, 'delta', 'content').to_s]
    end

    def parse_ollama_stream_line(line)
      stripped = line.to_s.strip
      return if stripped.empty?

      payload = JSON.parse(stripped)
      [payload, payload['response'].to_s]
    end

    def extract_stream_tokens(final_payload, provider)
      return unless final_payload.present?

      case provider.to_sym
      when :openai
        final_payload.dig('usage', 'total_tokens')
      when :ollama
        final_payload['eval_count'].to_i + final_payload['prompt_eval_count'].to_i
      end
    end

    def stream_metadata(final_payload, chunk_count, provider)
      payload = final_payload.is_a?(Hash) ? final_payload.deep_dup : {}
      payload['streamed'] = true
      payload['provider'] ||= provider.to_s
      payload['chunk_count'] = chunk_count
      payload
    end

    def openai_payload(prompt, model_setting, system_prompt:, json_response:, stream: false)
      payload = {
        model: model_setting.model_name,
        messages: [
          { role: 'system', content: system_prompt },
          { role: 'user', content: prompt }
        ]
      }

      payload[:response_format] = { type: 'json_object' } if json_response
      if stream
        payload[:stream] = true
        payload[:stream_options] = { include_usage: true }
      end
      payload
    end

    def ollama_payload(prompt, model_setting, system_prompt:, json_response:, stream: false)
      payload = {
        model: model_setting.model_name,
        prompt: [system_prompt, prompt].join("\n\n"),
        stream: stream
      }

      payload[:format] = 'json' if json_response
      payload
    end
  end
end