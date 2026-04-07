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
      response = @client.generate_curriculum(prompt: build_prompt, model_setting: model_setting)
      curriculum = parse_curriculum(response.fetch(:body))

      ActiveRecord::Base.transaction do
        @course.course_modules.destroy_all
        create_curriculum!(curriculum)

        AiContent.create!(
          cache_key: cache_key,
          content_type: :curriculum,
          body: response.fetch(:body),
          generated_at: Time.current,
          model_used: model_setting.model_name,
          tokens_used: response[:tokens_used],
          metadata: response[:raw_payload] || {}
        )
      end
    end

    def cache_key
      "curriculum:course:#{@course.id}:v#{@version}"
    end

    def build_prompt
      <<~PROMPT
        Generate a complete curriculum for this outcome-driven programming course.

        Course title: #{@course.title}
        Outcome: #{@course.outcome}
        Target goal: #{@course.target_goal}
        Difficulty: #{@course.difficulty}
        Duration days: #{@course.duration_days}

        Return valid JSON with this shape only:
        {
          "modules": [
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
                        { "body": "string", "is_correct": true }
                      ]
                    }
                  ]
                }
              ]
            }
          ]
        }

        Requirements:
        - Create thematic modules tied to the concrete outcome.
        - Create ordered lessons inside each module.
        - Lesson bodies must be concise and directly actionable.
        - Include 2 to 4 multiple choice questions per lesson when possible.
        - Use integer positions starting at 1.
      PROMPT
    end

    private

    def parse_curriculum(body)
      parsed = JSON.parse(body)
      modules = parsed['modules']
      raise ParseError, 'Missing modules payload' unless modules.is_a?(Array)

      parsed
    rescue JSON::ParserError => error
      raise ParseError, error.message
    end

    def create_curriculum!(curriculum)
      curriculum.fetch('modules').each do |module_payload|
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