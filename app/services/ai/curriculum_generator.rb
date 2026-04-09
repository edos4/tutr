module Ai
  class CurriculumGenerator
    class ParseError < StandardError; end

    MINIMUM_LESSON_BODY_WORDS = 80
    MAX_LESSON_BODY_REGENERATION_ATTEMPTS = 2

    def initialize(course:, version: 1, client: Ai::Client.new, model_resolver: Ai::ModelResolver.new)
      @course = course
      @version = version
      @client = client
      @model_resolver = model_resolver
    end

    def call
      cached_content = AiContent.find_by(cache_key: cache_key)
      return cached_content if cached_content.present?

      @lesson_body_regeneration_tokens_used = 0
      @lesson_body_regeneration_payloads = []
      @lesson_body_fallback_payloads = []

      model_setting = @model_resolver.call

      @course.course_modules.destroy_all
      @course.broadcast_editor_update!

      outline_result = generate_outline(model_setting:)
      persist_outline!(outline_result.fetch(:modules))
      @course.broadcast_editor_update!

      content_result = generate_module_content!(model_setting:)
      rebalance_persisted_lesson_schedule!
      @course.broadcast_editor_update!

      question_result = generate_lesson_questions!(model_setting:)

      AiContent.create!(
        cache_key: cache_key,
        content_type: :curriculum,
        body: serialize_persisted_curriculum,
        generated_at: Time.current,
        model_used: model_setting.model_name,
        tokens_used: total_tokens_used(outline_result, content_result, question_result),
        metadata: curriculum_metadata(outline_result:, content_result:, question_result:)
      )
    end

    def cache_key
      "curriculum:course:#{@course.id}:v#{@version}"
    end

    def build_outline_prompt
      <<~PROMPT
        Generate a course outline for this outcome-driven programming course.

        Course title: #{@course.title}
        Outcome: #{@course.outcome}
        Course content and syllabus requirements:
        #{@course.course_content}
        Target goal: #{@course.target_goal}
        Difficulty: #{@course.difficulty}
        Duration days: #{@course.duration_days}

        #{required_module_prompt_section}

        Return newline-delimited JSON only.
        Output one module per line and nothing else.
        Do not wrap the modules in an array or outer object.
        Do not use markdown, code fences, or commentary.

        Each line must be a standalone JSON object with this shape:
        {
          "title": "string",
          "description": "string",
          "position": 1
        }

        Requirements:
        - Treat the provided course content as authoritative when it includes a syllabus, module list, or required topics.
        - If the course content lists required modules or sections, generate one module for each listed item and preserve their order.
        - If required modules are provided above, keep those titles exactly as written.
        - Create thematic modules tied to the concrete outcome.
        - Focus on the module sequence only. Do not generate lessons or exam questions.
        - Use integer positions starting at 1.
      PROMPT
    end

    private

    def required_module_titles
      @required_module_titles ||= @course.course_content.to_s.each_line.filter_map do |line|
        line.strip.match(/^Module\s+\d+\s*:\s*(.+)$/i)&.captures&.first&.strip
      end.uniq
    end

    def required_module_prompt_section
      return '' if required_module_titles.empty?

      <<~PROMPT
        Required module titles:
        #{required_module_titles.each_with_index.map { |title, index| "#{index + 1}. #{title}" }.join("\n")}
      PROMPT
    end

    def generate_outline(model_setting:)
      stream_buffer = +''

      response = @client.stream_curriculum(prompt: build_outline_prompt, model_setting: model_setting) do |text_chunk|
        stream_buffer << text_chunk
      end

      modules = parse_outline_module_payloads(stream_buffer)
      raise ParseError, 'Missing modules payload' if modules.empty?

      {
        modules: modules,
        tokens_used: response[:tokens_used].to_i,
        raw_payload: response[:raw_payload]
      }
    end

    def parse_outline_module_payloads(buffer)
      parsed_payloads = parse_module_payloads(buffer)

      if required_module_titles.any?
        return required_module_titles.each_with_index.map do |module_title, index|
          source_payload = source_payload_for_required_module(parsed_payloads, module_title, index)

          {
            'title' => module_title,
            'description' => source_payload&.[]('description'),
            'position' => index + 1,
            'lessons' => []
          }
        end
      end

      parsed_payloads.map do |payload|
        {
          'title' => payload.fetch('title'),
          'description' => payload['description'],
          'position' => payload.fetch('position'),
          'lessons' => []
        }
      end
    end

    def source_payload_for_required_module(parsed_payloads, module_title, index)
      parsed_payloads.find do |payload|
        normalized_module_title(payload['title']) == normalized_module_title(module_title)
      end || parsed_payloads[index]
    end

    def normalized_module_title(title)
      title.to_s.strip.downcase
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

    def persist_outline!(module_payloads)
      module_payloads.each do |module_payload|
        @course.course_modules.create!(
          title: module_payload.fetch('title'),
          description: module_payload['description'],
          position: module_payload.fetch('position')
        )
      end
    end

    def generate_module_content!(model_setting:)
      total_tokens = 0
      raw_payloads = []
      course_modules = @course.course_modules.order(:position, :id).to_a

      course_modules.each_with_index do |course_module, index|
        response = @client.generate_curriculum(
          prompt: build_module_content_prompt(course_module: course_module, position: index + 1, total_modules: course_modules.size),
          model_setting: model_setting
        )

        lessons_payload = parse_lessons_payloads(response[:body])
        raise ParseError, "Missing lessons payload for #{course_module.title}" if lessons_payload.empty?

        normalized_lessons = normalize_lessons(lessons_payload)
        module_payload = {
          'title' => course_module.title,
          'description' => course_module.description,
          'position' => course_module.position,
          'lessons' => normalized_lessons
        }

        ensure_module_lessons_meet_length!(module_payload, model_setting: model_setting)
        persist_lessons!(course_module, normalized_lessons)
        @course.broadcast_editor_update!

        total_tokens += response[:tokens_used].to_i
        raw_payloads << {
          'module_title' => course_module.title,
          'raw_payload' => response[:raw_payload]
        }
      end

      {
        tokens_used: total_tokens,
        raw_payload: {
          'provider' => model_setting.provider,
          'mode' => 'module_content',
          'responses' => raw_payloads
        }
      }
    end

    def build_module_content_prompt(course_module:, position:, total_modules:)
      <<~PROMPT
        Generate lesson content for exactly one module in this programming course.

        Course title: #{@course.title}
        Outcome: #{@course.outcome}
        Course content and syllabus requirements:
        #{@course.course_content}
        Target goal: #{@course.target_goal}
        Difficulty: #{@course.difficulty}
        Duration days: #{@course.duration_days}

        Module #{position} of #{total_modules} title: #{course_module.title}
        Module description: #{course_module.description}

        Return exactly one JSON object and nothing else.
        Do not use markdown, code fences, or commentary.

        The JSON object must have this shape:
        {
          "lessons": [
            {
              "title": "string",
              "body": "string",
              "position": 1,
              "due_offset_days": 1
            }
          ]
        }

        Requirements:
        - Cover only this module, not the whole course.
        - Keep the material very basic for entry-level students with no prior programming experience. Be very thorough in the explanations and instructions.
        - Create ordered lessons inside the module.
        - Lesson bodies must be substantial and directly actionable, with enough detail to teach the concept step by step, explain why it matters, and give the learner clear practice work.
        - Each lesson body should be at least 3 short paragraphs or the equivalent amount of detailed instructional content.
        - Do not generate exam questions in this step.
        - Use integer positions starting at 1.
      PROMPT
    end

    def parse_lessons_payloads(body)
      parse_collection_payload(body, key: 'lessons', single_payload_keys: %w[title body])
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
          'body' => payload['body'].to_s.strip,
          'position' => integer_value(payload['position'], index),
          'due_offset_days' => integer_value(payload['due_offset_days'], index),
          'questions' => normalize_questions(Array(payload['questions']))
        }
      end
    end

    def persist_lessons!(course_module, lessons_payload)
      course_module.lessons.destroy_all

      Array(lessons_payload).each do |lesson_payload|
        course_module.lessons.create!(
          title: lesson_payload.fetch('title'),
          body: lesson_payload['body'],
          position: lesson_payload.fetch('position'),
          due_offset_days: lesson_payload['due_offset_days'],
          is_preview: lesson_payload.fetch('position') == 1
        )
      end
    end

    def ensure_module_lessons_meet_length!(module_payload, model_setting:)
      lessons = Array(module_payload['lessons'])

      lessons.each_with_index do |lesson_payload, index|
        ensure_lesson_body_meets_length!(
          module_payload: module_payload,
          lesson_payload: lesson_payload,
          lesson_position: index + 1,
          total_lessons: lessons.size,
          model_setting: model_setting
        )
      end
    end

    def ensure_lesson_body_meets_length!(module_payload:, lesson_payload:, lesson_position:, total_lessons:, model_setting:)
      lesson_payload['body'] = lesson_payload['body'].to_s.strip
      return if lesson_body_long_enough?(lesson_payload['body'])

      MAX_LESSON_BODY_REGENERATION_ATTEMPTS.times do
        regenerated_body, response = regenerate_lesson_body(
          module_payload: module_payload,
          lesson_payload: lesson_payload,
          lesson_position: lesson_position,
          total_lessons: total_lessons,
          model_setting: model_setting
        )

        lesson_payload['body'] = regenerated_body
        track_lesson_body_regeneration!(response, module_payload: module_payload, lesson_payload: lesson_payload)
        return if lesson_body_long_enough?(regenerated_body)
      rescue ParseError
        next
      end

      lesson_payload['body'] = synthesize_lesson_body(module_payload:, lesson_payload:)
      track_lesson_body_fallback!(module_payload:, lesson_payload:)
    end

    def regenerate_lesson_body(module_payload:, lesson_payload:, lesson_position:, total_lessons:, model_setting:)
      response = @client.generate_curriculum(
        prompt: build_lesson_body_regeneration_prompt(
          module_payload: module_payload,
          lesson_payload: lesson_payload,
          lesson_position: lesson_position,
          total_lessons: total_lessons
        ),
        model_setting: model_setting
      )

      [parse_regenerated_lesson_body(response[:body]), response]
    end

    def build_lesson_body_regeneration_prompt(module_payload:, lesson_payload:, lesson_position:, total_lessons:)
      <<~PROMPT
        Rewrite this lesson body for an outcome-driven programming course because the current draft is too short.

        Course title: #{@course.title}
        Outcome: #{@course.outcome}
        Course content and syllabus requirements:
        #{@course.course_content}
        Target goal: #{@course.target_goal}
        Difficulty: #{@course.difficulty}
        Duration days: #{@course.duration_days}

        Module title: #{module_payload.fetch('title')}
        Module description: #{module_payload['description']}
        Lesson #{lesson_position} of #{total_lessons} title: #{lesson_payload.fetch('title')}
        Current short lesson body:
        #{lesson_payload['body']}

        Return exactly one JSON object and nothing else.
        Do not use markdown, code fences, or commentary.

        The JSON object must have this shape:
        {
          "body": "string"
        }

        Requirements:
        - Rewrite only the lesson body.
        - Keep the lesson appropriate for entry-level students with no prior programming experience.
        - The body must be directly instructional, practical, and specific.
        - The body must be at least #{MINIMUM_LESSON_BODY_WORDS} words.
        - The body should read like at least 3 short paragraphs or the equivalent amount of detailed instructional content.
        - Explain what the learner is doing, why it matters, and what to practice next.
      PROMPT
    end

    def parse_regenerated_lesson_body(body)
      payload = JSON.parse(strip_code_fences(body).strip)
      regenerated_body = payload['body'].to_s.strip
      raise ParseError, 'Regenerated lesson body is missing' if regenerated_body.empty?

      regenerated_body
    rescue JSON::ParserError => error
      raise ParseError, error.message
    end

    def lesson_body_long_enough?(body)
      body.to_s.scan(/\b[[:alnum:]][[:alnum:]'-]*\b/).size >= MINIMUM_LESSON_BODY_WORDS
    end

    def track_lesson_body_regeneration!(response, module_payload:, lesson_payload:)
      @lesson_body_regeneration_tokens_used += response[:tokens_used].to_i
      @lesson_body_regeneration_payloads << {
        'module_title' => module_payload['title'],
        'lesson_title' => lesson_payload['title'],
        'raw_payload' => response[:raw_payload]
      }
    end

    def synthesize_lesson_body(module_payload:, lesson_payload:)
      lesson_title = lesson_payload.fetch('title')
      module_title = module_payload.fetch('title')
      existing_body = lesson_payload['body'].to_s.strip
      opening_guidance = if existing_body.present?
        existing_body
      else
        "Start by defining what #{lesson_title.downcase} means in practical terms and identify the result the learner should produce before moving on."
      end

      <<~BODY.strip
        #{lesson_title} sits inside the #{module_title} module and should move the learner toward #{@course.outcome}. Start by grounding the lesson in one clear task, explain the core concept in direct language, and show the learner what successful progress looks like before they write or change anything. #{opening_guidance}

        Work through the concept in a small sequence instead of abstract theory. Show the learner what to inspect first, what to type or change next, what result should appear, and how to tell whether the result is correct. If the lesson involves code, encourage short experiments, visible output, and deliberate comparison between expected behavior and actual behavior so debugging becomes part of the learning process instead of a surprise.

        End the lesson with concrete practice. Ask the learner to repeat the workflow with a small variation, explain what changed, and summarize why this skill matters inside the broader course. The goal is to leave the learner with a usable next step, a clearer mental model, and enough repetition to carry the concept into the next lesson with confidence.
      BODY
    end

    def track_lesson_body_fallback!(module_payload:, lesson_payload:)
      @lesson_body_fallback_payloads << {
        'module_title' => module_payload['title'],
        'lesson_title' => lesson_payload['title'],
        'reason' => 'synthesized_after_short_regenerations'
      }
    end

    def rebalance_persisted_lesson_schedule!
      lessons = persisted_lessons
      return if lessons.empty?

      due_offsets = scheduled_due_offsets(lessons.size)

      lessons.each_with_index do |lesson, index|
        due_offset_days = due_offsets[index]
        next if due_offset_days.nil? || lesson.due_offset_days == due_offset_days

        lesson.update!(due_offset_days: due_offset_days)
      end
    end

    def generate_lesson_questions!(model_setting:)
      total_tokens = 0
      raw_payloads = []
      lessons = persisted_lessons

      lessons.each_with_index do |lesson, index|
        response = @client.generate_curriculum(
          prompt: build_lesson_questions_prompt(lesson: lesson, position: index + 1, total_lessons: lessons.size),
          model_setting: model_setting
        )

        questions_payload = parse_questions_payloads(response[:body])
        raise ParseError, "Missing questions payload for #{lesson.title}" if questions_payload.empty?

        normalized_questions = normalize_questions(questions_payload)
        persist_questions!(lesson, normalized_questions)
        @course.broadcast_editor_update!

        total_tokens += response[:tokens_used].to_i
        raw_payloads << {
          'module_title' => lesson.course_module.title,
          'lesson_title' => lesson.title,
          'raw_payload' => response[:raw_payload]
        }
      end

      {
        tokens_used: total_tokens,
        raw_payload: {
          'provider' => model_setting.provider,
          'mode' => 'lesson_questions',
          'responses' => raw_payloads
        }
      }
    end

    def build_lesson_questions_prompt(lesson:, position:, total_lessons:)
      <<~PROMPT
        Generate exam questions for exactly one lesson in this programming course.

        Course title: #{@course.title}
        Outcome: #{@course.outcome}
        Course content and syllabus requirements:
        #{@course.course_content}
        Target goal: #{@course.target_goal}
        Difficulty: #{@course.difficulty}
        Duration days: #{@course.duration_days}

        Module title: #{lesson.course_module.title}
        Lesson #{position} of #{total_lessons} title: #{lesson.title}
        Lesson body:
        #{lesson.body}

        Return exactly one JSON object and nothing else.
        Do not use markdown, code fences, or commentary.

        The JSON object must have this shape:
        {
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

        Requirements:
        - Cover only this lesson.
        - Include 2 to 4 multiple choice questions when possible.
        - Every question must include exactly 4 choices with exactly one correct answer.
        - Keep the questions practical and aligned to the lesson body.
        - Use integer positions starting at 1.
      PROMPT
    end

    def parse_questions_payloads(body)
      parse_collection_payload(body, key: 'questions', single_payload_keys: %w[body topic])
    end

    def parse_collection_payload(body, key:, single_payload_keys:)
      stripped_payload = strip_code_fences(body).strip
      return [] if stripped_payload.empty?

      parsed_payload = JSON.parse(stripped_payload)
      return parsed_payload if parsed_payload.is_a?(Array)

      payload = parsed_payload.stringify_keys
      return Array(payload.fetch(key)) if payload.key?(key)
      return [payload] if single_payload_keys.all? { |payload_key| payload.key?(payload_key) }

      stripped_payload.lines.filter_map do |line|
        stripped_line = line.strip
        next if stripped_line.empty?

        JSON.parse(stripped_line)
      end
    rescue JSON::ParserError => error
      raise ParseError, error.message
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

    def scheduled_due_offsets(total_lessons)
      duration_days = [integer_value(@course.duration_days, 1), 1].max
      return [1] if total_lessons <= 1 || duration_days == 1

      Array.new(total_lessons) do |index|
        1 + ((index * (duration_days - 1).to_f) / (total_lessons - 1)).round
      end
    end

    def persisted_lessons
      @course.course_modules.order(:position).includes(:lessons).flat_map do |course_module|
        course_module.lessons.sort_by(&:position)
      end
    end

    def persist_questions!(lesson, questions_payload)
      lesson.questions.destroy_all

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

    def serialize_persisted_curriculum
      course = Course.for_editor(@course.id)

      JSON.generate(
        {
          modules: course.course_modules.map do |course_module|
            {
              title: course_module.title,
              description: course_module.description,
              position: course_module.position,
              lessons: course_module.lessons.map do |lesson|
                {
                  title: lesson.title,
                  body: lesson.body,
                  position: lesson.position,
                  due_offset_days: lesson.due_offset_days,
                  questions: lesson.questions.map do |question|
                    {
                      body: question.body,
                      topic: question.topic,
                      explanation: question.explanation,
                      position: question.position,
                      choices: question.choices.sort_by(&:id).map do |choice|
                        {
                          body: choice.body,
                          is_correct: choice.is_correct
                        }
                      end
                    }
                  end
                }
              end
            }
          end
        }
      )
    end

    def total_tokens_used(outline_result, content_result, question_result)
      outline_result[:tokens_used].to_i + content_result[:tokens_used].to_i + question_result[:tokens_used].to_i + @lesson_body_regeneration_tokens_used
    end

    def curriculum_metadata(outline_result:, content_result:, question_result:)
      metadata = {
        'outline' => outline_result[:raw_payload],
        'module_content' => content_result[:raw_payload],
        'lesson_questions' => question_result[:raw_payload]
      }

      metadata['lesson_body_regenerations'] = @lesson_body_regeneration_payloads if @lesson_body_regeneration_payloads.any?
      metadata['lesson_body_fallbacks'] = @lesson_body_fallback_payloads if @lesson_body_fallback_payloads.any?

      metadata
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
  end
end
