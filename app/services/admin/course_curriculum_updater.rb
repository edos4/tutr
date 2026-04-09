module Admin
  class CourseCurriculumUpdater
    def initialize(course:, params:)
      @course = course
      @params = params
    end

    def call
      modules_attributes.each.with_index(1) do |module_attributes, module_index|
        course_module = @course.course_modules.find(module_attributes.fetch('id'))
        course_module.update!(
          title: module_attributes.fetch('title'),
          description: module_attributes['description'],
          position: module_index
        )

        sync_lessons!(course_module, module_attributes['lessons_attributes'])
      end
    end

    private

    def sync_lessons!(course_module, raw_lessons)
      normalize_collection(raw_lessons).each.with_index(1) do |lesson_attributes, lesson_index|
        lesson = course_module.lessons.find(lesson_attributes.fetch('id'))
        lesson.update!(
          title: lesson_attributes.fetch('title'),
          body: lesson_attributes['body'],
          due_offset_days: lesson_attributes['due_offset_days'],
          position: lesson_index,
          is_preview: lesson_index == 1
        )

        sync_questions!(lesson, lesson_attributes['questions_attributes'])
      end
    end

    def sync_questions!(lesson, raw_questions)
      normalize_collection(raw_questions).each.with_index(1) do |question_attributes, question_index|
        question = lesson.questions.find(question_attributes.fetch('id'))
        question_type = question_attributes.fetch('question_type')

        question.update!(
          body: question_attributes.fetch('body'),
          topic: question_attributes.fetch('topic'),
          explanation: question_attributes['explanation'],
          question_type: question_type,
          position: question_index
        )

        if question_type == 'code_output'
          sync_coding_question!(lesson, question_attributes['coding_question_attributes'])
        else
          sync_choices!(question, question_attributes['choices_attributes'])
        end
      end
    end

    def sync_choices!(question, raw_choices)
      normalize_collection(raw_choices).each do |choice_attributes|
        choice = question.choices.find(choice_attributes.fetch('id'))
        choice.update!(
          body: choice_attributes.fetch('body'),
          is_correct: ActiveModel::Type::Boolean.new.cast(choice_attributes['is_correct'])
        )
      end

      question.reload
      raise ActiveRecord::RecordInvalid, question unless question.valid?
    end

    def sync_coding_question!(lesson, coding_question_attributes)
      attributes = coding_question_attributes.to_h if coding_question_attributes.respond_to?(:to_h)
      attributes ||= coding_question_attributes || {}
      return if attributes.blank?

      coding_question = if attributes['id'].present?
                          lesson.coding_questions.find(attributes.fetch('id'))
                        else
                          lesson.coding_questions.first_or_initialize
                        end

      coding_question.update!(
        prompt: attributes.fetch('prompt'),
        expected_output: attributes.fetch('expected_output'),
        validation_type: attributes.fetch('validation_type'),
        language: attributes.fetch('language')
      )
    end

    def modules_attributes
      normalize_collection(@params[:modules_attributes] || @params['modules_attributes'])
    end

    def normalize_collection(raw_value)
      normalized_value = normalize_value(raw_value)

      case normalized_value
      when Array
        normalized_value.filter_map do |item|
          item if item.is_a?(Hash)
        end
      when Hash
        if collection_hash?(normalized_value)
          normalized_value.values.filter_map do |item|
            item if item.is_a?(Hash)
          end
        else
          [normalized_value]
        end
      else
        []
      end
    end

    def normalize_value(raw_value)
      case raw_value
      when ActionController::Parameters
        normalize_value(raw_value.to_h)
      when Hash
        raw_value.transform_values { |value| normalize_value(value) }
      when Array
        raw_value.map { |value| normalize_value(value) }
      else
        raw_value
      end
    end

    def collection_hash?(raw_value)
      raw_value.keys.all? { |key| key.to_s.match?(/\A(?:\d+|new_[[:alnum:]]+)\z/) }
    end
  end
end