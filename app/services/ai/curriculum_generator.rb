module Ai
  class CurriculumGenerator
    class ParseError < StandardError; end

    def initialize(course:, version: 1, client: Ai::Client.new, model_resolver: Ai::ModelResolver.new)
      @course = course
      @version = version
      @client = client
      @model_resolver = model_resolver
    end

    def call
      cached_content = AiContent.find_by(cache_key: cache_key)
      return cached_content if cached_content.present?

      model_setting = @model_resolver.call
      streamed_modules = []

      @course.course_modules.destroy_all
      @course.broadcast_editor_update!

      response = if required_module_titles.any?
        generate_required_modules(model_setting:, streamed_modules:)
      else
        generate_open_curriculum(model_setting:, streamed_modules:)
      end

      raise ParseError, 'Missing modules payload' if streamed_modules.empty?

      serialized_curriculum = JSON.generate({ modules: streamed_modules })

      AiContent.create!(
        cache_key: cache_key,
        content_type: :curriculum,
        body: serialized_curriculum,
        generated_at: Time.current,
        model_used: model_setting.model_name,
        tokens_used: response[:tokens_used],
        metadata: response[:raw_payload] || {}
      )
    end

    def cache_key
      "curriculum:course:#{@course.id}:v#{@version}"
    end

    def build_prompt
      <<~PROMPT
        Generate a complete curriculum for this outcome-driven programming course.

        Course title: #{@course.title}
        Outcome: #{@course.outcome}
        Course description and syllabus requirements:
        #{@course.description}
        Target goal: #{@course.target_goal}
        Difficulty: #{@course.difficulty}
        Duration days: #{@course.duration_days}

        Return newline-delimited JSON only.
        Output one module per line and nothing else.
        Do not wrap the modules in an array or outer object.
        Do not use markdown, code fences, or commentary.

        Each line must be a standalone JSON object with this shape:
        {
          "title": "string",
          "description": "string",
          "position": 1,
          "lessons": [
            {
              "title": "string",
              "body": "string",
              "position": 1,
              "due_offset_days": 1,
              "questions": [
                {
                  "body": "string",
                  "topic": "string",
                  "explanation": "string",
                  "position": 1,
                  "choices": [
                    { "body": "string", "is_correct": true },
                    { "body": "string", "is_correct": false },
                    { "body": "string", "is_correct": false },
                    { "body": "string", "is_correct": false }
                  ]
                }
              ]
            }
          ]
        }

        Requirements:
        - Treat the provided course description as authoritative when it includes a syllabus, module list, or required topics.
        - If the description lists required modules or sections, generate one module for each listed item and preserve their order.
        - Create thematic modules tied to the concrete outcome.
        - Stream modules in position order, one JSON line at a time.
        - Create ordered lessons inside each module.
        - Lesson bodies must be concise and directly actionable.
        - Include 2 to 4 multiple choice questions per lesson when possible.
        - Every question must include exactly 4 choices with exactly one correct answer.
        - Use integer positions starting at 1.
      PROMPT
    end

    private

    def required_module_titles
      @required_module_titles ||= @course.description.to_s.each_line.filter_map do |line|
        line.strip.match(/^Module\s+\d+\s*:\s*(.+)$/i)&.captures&.first&.strip
      end.uniq
    end

    def generate_required_modules(model_setting:, streamed_modules:)
      total_tokens = 0
      raw_payloads = []

      required_module_titles.each_with_index do |module_title, index|
        response, stream_buffer = stream_module_prompt(
          build_required_module_prompt(
            module_title:,
            position: index + 1,
            total_modules: required_module_titles.size
          ),
          model_setting:
        )

        module_payload = parse_required_module_payload(
          stream_buffer,
          module_title:,
          position: index + 1
        )

        streamed_modules << module_payload
        persist_module!(module_payload)
        @course.broadcast_editor_update!

        total_tokens += response[:tokens_used].to_i
        raw_payloads << response[:raw_payload]
      end

      {
        tokens_used: total_tokens,
        raw_payload: {
          'provider' => model_setting.provider,
          'streamed' => true,
          'mode' => 'required_modules',
          'required_module_titles' => required_module_titles,
          'responses' => raw_payloads
        }
      }
    end

    def generate_open_curriculum(model_setting:, streamed_modules:)
      stream_buffer = +''

      response = @client.stream_curriculum(prompt: build_prompt, model_setting: model_setting) do |text_chunk|
        stream_buffer << text_chunk
        stream_buffer = consume_stream_buffer(stream_buffer, streamed_modules)
      end

      finalize_stream_buffer!(stream_buffer, streamed_modules)
      response
    end

    def stream_module_prompt(prompt, model_setting:)
      stream_buffer = +''
      response = @client.stream_curriculum(prompt:, model_setting:) do |text_chunk|
        stream_buffer << text_chunk
      end

      [response, stream_buffer]
    end

    def build_required_module_prompt(module_title:, position:, total_modules:)
      <<~PROMPT
        Generate exactly one curriculum module for this programming course.

        Course title: #{@course.title}
        Outcome: #{@course.outcome}
        Course description and syllabus requirements:
        #{@course.description}
        Target goal: #{@course.target_goal}
        Difficulty: #{@course.difficulty}
        Duration days: #{@course.duration_days}

        Required module #{position} of #{total_modules}:
        #{module_title}

        Return exactly one JSON object and nothing else.
        Do not wrap the module in an array or outer object.
        Do not use markdown, code fences, or commentary.

        The JSON object must have this shape:
        {
          "title": "#{module_title}",
          "description": "string",
          "position": #{position},
          "lessons": [
            {
              "title": "string",
              "body": "string",
              "position": 1,
              "due_offset_days": 1,
              "questions": [
                {
                  "body": "string",
                  "topic": "string",
                  "explanation": "string",
                  "position": 1,
                  "choices": [
                    { "body": "string", "is_correct": true },
                    { "body": "string", "is_correct": false },
                    { "body": "string", "is_correct": false },
                    { "body": "string", "is_correct": false }
                  ]
                }
              ]
            }
          ]
        }

        Requirements:
        - The title must remain exactly: #{module_title}
        - Cover only this module, not the whole course.
        - Keep the material very basic for entry-level students with no prior programming experience.
        - Create ordered lessons inside the module.
        - Lesson bodies must be concise and directly actionable.
        - Include 2 to 4 multiple choice questions per lesson when possible.
        - Every question must include exactly 4 choices with exactly one correct answer.
      PROMPT
    end

    def parse_required_module_payload(buffer, module_title:, position:)
      module_payloads = parse_module_payloads(buffer)
      raise ParseError, "Missing module payload for #{module_title}" if module_payloads.empty?

      module_payload = module_payloads.first
      module_payload['title'] = module_title
      module_payload['position'] = position
      module_payload
    end

    def parse_module_payloads(buffer)
      stripped_payload = strip_code_fences(buffer).strip
      return [] if stripped_payload.empty?

      if wrapped_curriculum_payload?(stripped_payload)
        return parse_curriculum(stripped_payload).fetch('modules').map.with_index(1) do |module_payload, index|
          normalize_module_payload(module_payload, default_position: index)
        end
      end

      stripped_payload.lines.filter_map.with_index(1) do |line, index|
        payload = line.strip
        next if payload.empty?

        normalize_module_payload(JSON.parse(payload), default_position: index)
      end.presence || [normalize_module_payload(JSON.parse(stripped_payload), default_position: 1)]
    rescue JSON::ParserError => error
      raise ParseError, error.message
    end

    def consume_stream_buffer(buffer, streamed_modules)
      while (newline_index = buffer.index("\n"))
        line = buffer.slice!(0, newline_index)
        buffer.slice!(0)
        append_stream_payload!(line, streamed_modules)
      end

      buffer
    end

    def finalize_stream_buffer!(buffer, streamed_modules)
      stripped_buffer = strip_code_fences(buffer).strip
      return if stripped_buffer.empty?

      append_stream_payload!(stripped_buffer, streamed_modules)
    end

    def append_stream_payload!(payload_text, streamed_modules)
      parse_module_payloads(payload_text).each do |module_payload|
        append_module_payload!(module_payload, streamed_modules)
      end
    end

    def append_module_payload!(module_payload, streamed_modules)
      normalized_module = normalize_module_payload(module_payload, default_position: streamed_modules.size + 1)
      return if streamed_modules.any? { |existing| existing['position'] == normalized_module['position'] }

      streamed_modules << normalized_module
      persist_module!(normalized_module)
      @course.broadcast_editor_update!
    end

    def normalize_module_payload(module_payload, default_position:)
      payload = module_payload.stringify_keys

      {
        'title' => payload.fetch('title'),
        'description' => payload['description'],
        'position' => integer_value(payload['position'], default_position),
        'lessons' => normalize_lessons(Array(payload['lessons']))
      }
    end

    def normalize_lessons(lessons_payload)
      lessons_payload.map.with_index(1) do |lesson_payload, index|
        payload = lesson_payload.stringify_keys

        {
          'title' => payload.fetch('title'),
          'body' => payload['body'],
          'position' => integer_value(payload['position'], index),
          'due_offset_days' => integer_value(payload['due_offset_days'], index),
          'questions' => normalize_questions(Array(payload['questions']))
        }
      end
    end

    def normalize_questions(questions_payload)
      questions_payload.map.with_index(1) do |question_payload, index|
        payload = question_payload.stringify_keys
        normalized_choices = normalize_choices(Array(payload['choices']))

        {
          'body' => payload.fetch('body'),
          'topic' => payload.fetch('topic'),
          'explanation' => payload['explanation'],
          'position' => integer_value(payload['position'], index),
          'choices' => normalized_choices
        }
      end
    end

    def normalize_choices(choices_payload)
      normalized_choices = choices_payload.filter_map do |choice_payload|
        payload = choice_payload.stringify_keys
        body = payload['body'].to_s.strip
        next if body.empty?

        {
          'body' => body,
          'is_correct' => ActiveModel::Type::Boolean.new.cast(payload['is_correct'])
        }
      end

      raise ParseError, 'MCQ choices are missing' if normalized_choices.empty?

      correct_index = normalized_choices.index { |choice| choice['is_correct'] } || 0
      normalized_choices.each_with_index.map do |choice, index|
        choice.merge('is_correct' => index == correct_index)
      end
    end

    def integer_value(value, fallback)
      Integer(value, exception: false) || fallback
    end

    def strip_code_fences(text)
      text.to_s.gsub(/\A```(?:json)?\s*|\s*```\z/, '')
    end

    def wrapped_curriculum_payload?(payload_text)
      payload_text.include?('"modules"')
    end

    def parse_curriculum(body)
      parsed = JSON.parse(body)
      modules = parsed['modules']
      raise ParseError, 'Missing modules payload' unless modules.is_a?(Array)

      parsed
    rescue JSON::ParserError => error
      raise ParseError, error.message
    end

    def persist_module!(module_payload)
      course_module = @course.course_modules.create!(
        title: module_payload.fetch('title'),
        description: module_payload['description'],
        position: module_payload.fetch('position')
      )

      Array(module_payload['lessons']).each do |lesson_payload|
        lesson = course_module.lessons.create!(
          title: lesson_payload.fetch('title'),
          body: lesson_payload['body'],
          position: lesson_payload.fetch('position'),
          due_offset_days: lesson_payload['due_offset_days'],
          is_preview: lesson_payload.fetch('position') == 1
        )

        create_questions!(lesson, lesson_payload['questions'])
      end
    end

    def create_questions!(lesson, questions_payload)
      Array(questions_payload).each do |question_payload|
        question = lesson.questions.build(
          body: question_payload.fetch('body'),
          question_type: :mcq,
          topic: question_payload.fetch('topic'),
          explanation: question_payload['explanation'],
          position: question_payload['position']
        )

        Array(question_payload['choices']).each do |choice_payload|
          question.choices.build(
            body: choice_payload.fetch('body'),
            is_correct: choice_payload.fetch('is_correct')
          )
        end

        question.save!
      end
    end
  end
end