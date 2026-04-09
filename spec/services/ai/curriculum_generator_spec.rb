RSpec.describe Ai::CurriculumGenerator, type: :service do
  let(:course) { create(:course, creator: create(:user, :teacher)) }
  let(:detailed_lesson_body) do
    <<~TEXT.squish
      Start by opening the toolchain you need and naming the exact result you expect to produce before the lesson ends.
      Work through the concept one small step at a time, checking the output after every change so you can connect each instruction to a visible result.
      When something behaves differently than expected, compare the input, the code, and the output to isolate the mistake and correct it deliberately.
      Finish by repeating the same workflow on your own with a slightly different example so the skill becomes practical instead of remaining theoretical.
      Wrap up by summarizing what changed, why the result matters, and what the learner should practice once more without copying the exact same example.
    TEXT
  end

  describe '#call' do
    it 'generates the outline first, then lesson content, then exam questions' do
      course.update!(
        description: 'A beginner Python course.',
        course_content: 'Start with setup, variables, and control flow. End with enough practice to write basic Python scripts.'
      )

      setting = create(:ai_model_setting, :active, environment: :test, model_name: 'gpt-4o-test')
      client = instance_double(Ai::Client)
      resolver = instance_double(Ai::ModelResolver, call: setting)
      prompts = []
      allow(course).to receive(:broadcast_editor_update!)

      outline_body = [
        {
          title: 'Outcome Mapping',
          description: 'Define the transformation, delivery path, and proof points.',
          position: 1
        },
        {
          title: 'Delivery Loop',
          description: 'Turn the promised result into execution steps and feedback loops.',
          position: 2
        }
      ].map(&:to_json).join("\n")

      allow(client).to receive(:stream_curriculum) do |args, &block|
        expect(args[:prompt]).to include(course.title, course.outcome, course.course_content, course.target_goal, course.difficulty, course.duration_days.to_s)
        expect(args[:prompt]).to include('Focus on the module sequence only. Do not generate lessons or exam questions.')
        expect(args[:model_setting]).to eq(setting)

        outline_body.each_char.each_slice(24) do |slice|
          block.call(slice.join)
        end

        {
          body: outline_body,
          tokens_used: 40,
          raw_payload: { 'provider' => 'openai', 'stage' => 'outline' }
        }
      end

      allow(client).to receive(:generate_curriculum) do |args|
        prompts << args[:prompt]
        expect(args[:model_setting]).to eq(setting)

        case args[:prompt]
        when /Module 1 of 2 title: Outcome Mapping/
          {
            body: {
              lessons: [
                {
                  title: 'Clarify the promised result',
                  body: detailed_lesson_body,
                  position: 1,
                  due_offset_days: 1
                }
              ]
            }.to_json,
            tokens_used: 30,
            raw_payload: { 'provider' => 'openai', 'stage' => 'content', 'module' => 'Outcome Mapping' }
          }
        when /Module 2 of 2 title: Delivery Loop/
          {
            body: {
              lessons: [
                {
                  title: 'Implement the first deliverable',
                  body: detailed_lesson_body,
                  position: 1,
                  due_offset_days: 3
                }
              ]
            }.to_json,
            tokens_used: 32,
            raw_payload: { 'provider' => 'openai', 'stage' => 'content', 'module' => 'Delivery Loop' }
          }
        when /Lesson 1 of 2 title: Clarify the promised result/
          {
            body: {
              questions: [
                {
                  body: 'What should the lesson clarify?',
                  topic: 'Outcomes',
                  explanation: 'The learner needs a concrete end state.',
                  position: 1,
                  choices: [
                    { body: 'The exact end result', is_correct: true },
                    { body: 'A random tool list', is_correct: false },
                    { body: 'An unrelated framework', is_correct: false },
                    { body: 'A vague aspiration', is_correct: false }
                  ]
                }
              ]
            }.to_json,
            tokens_used: 12,
            raw_payload: { 'provider' => 'openai', 'stage' => 'questions', 'lesson' => 'Clarify the promised result' }
          }
        when /Lesson 2 of 2 title: Implement the first deliverable/
          {
            body: {
              questions: [
                {
                  body: 'What should be implemented first?',
                  topic: 'Execution',
                  explanation: 'Visible progress matters.',
                  position: 1,
                  choices: [
                    { body: 'The smallest useful deliverable', is_correct: true },
                    { body: 'Everything at once', is_correct: false },
                    { body: 'Only documentation', is_correct: false },
                    { body: 'Unrelated polish', is_correct: false }
                  ]
                }
              ]
            }.to_json,
            tokens_used: 14,
            raw_payload: { 'provider' => 'openai', 'stage' => 'questions', 'lesson' => 'Implement the first deliverable' }
          }
        else
          raise "Unexpected prompt: #{args[:prompt]}"
        end
      end

      described_class.new(course: course, client: client, model_resolver: resolver).call

      expect(course.course_modules.count).to eq(2)
      expect(Lesson.where(module_id: course.course_modules).count).to eq(2)
      expect(Question.where(lesson_id: course.lessons).count).to eq(2)
      expect(AiContent.find_by(cache_key: "curriculum:course:#{course.id}:v1")).to have_attributes(model_used: 'gpt-4o-test', tokens_used: 128)
      expect(course.course_modules.order(:position).flat_map { |course_module| course_module.lessons.order(:position).pluck(:due_offset_days) }).to eq([1, course.duration_days])
      expect(prompts.grep(/Do not generate exam questions in this step/).size).to eq(2)
      expect(prompts.grep(/Generate exam questions for exactly one lesson/).size).to eq(2)
      expect(course).to have_received(:broadcast_editor_update!).exactly(7).times
    end

    it 'skips the API call when cached content exists' do
      cached = create(:ai_content, cache_key: "curriculum:course:#{course.id}:v1")
      client = instance_double(Ai::Client)

      generator = described_class.new(course: course, client: client, model_resolver: instance_double(Ai::ModelResolver))

      expect(generator.call).to eq(cached)
    end

    it 'rolls back created records on outline parse failure' do
      setting = create(:ai_model_setting, :active, environment: :test)
      client = instance_double(Ai::Client)
      resolver = instance_double(Ai::ModelResolver, call: setting)
      allow(client).to receive(:stream_curriculum).and_yield('not-json').and_return(body: 'not-json', tokens_used: 0, raw_payload: {})

      expect do
        described_class.new(course: course, client: client, model_resolver: resolver).call
      end.to raise_error(Ai::CurriculumGenerator::ParseError)

      expect(course.course_modules.count).to eq(0)
      expect(AiContent.where(cache_key: "curriculum:course:#{course.id}:v1")).to be_empty
    end

    it 'generates each required module listed in the course content explicitly' do
      course.update!(course_content: <<~TEXT)
        Module 1: Introduction to Python Programming
        Module 2: Control Structures and Operators
      TEXT

      setting = create(:ai_model_setting, :active, environment: :test, model_name: 'gpt-4o-test')
      client = instance_double(Ai::Client)
      resolver = instance_double(Ai::ModelResolver, call: setting)
      outline_prompts = []
      allow(course).to receive(:broadcast_editor_update!)

      allow(client).to receive(:stream_curriculum) do |args, &block|
        outline_prompts << args[:prompt]
        body = [
          { title: 'Ignored by enforcement', description: 'Intro module', position: 99 },
          { title: 'Also ignored', description: 'Control flow module', position: 42 }
        ].map(&:to_json).join("\n")

        block.call(body)
        { body: body, tokens_used: 20, raw_payload: { 'provider' => 'openai' } }
      end

      allow(client).to receive(:generate_curriculum) do |args|
        case args[:prompt]
        when /Module 1 of 2 title: Introduction to Python Programming/
          {
            body: {
              lessons: [
                {
                  title: 'Python setup',
                  body: detailed_lesson_body,
                  position: 1,
                  due_offset_days: 1
                }
              ]
            }.to_json,
            tokens_used: 18,
            raw_payload: { 'provider' => 'openai' }
          }
        when /Module 2 of 2 title: Control Structures and Operators/
          {
            body: {
              lessons: [
                {
                  title: 'If statements',
                  body: detailed_lesson_body,
                  position: 1,
                  due_offset_days: 1
                }
              ]
            }.to_json,
            tokens_used: 18,
            raw_payload: { 'provider' => 'openai' }
          }
        when /Lesson 1 of 2 title: Python setup/
          {
            body: {
              questions: [
                {
                  body: 'Which command prints text?',
                  topic: 'Syntax',
                  explanation: 'print outputs text.',
                  position: 1,
                  choices: [
                    { body: 'print()', is_correct: true },
                    { body: 'echo()', is_correct: false },
                    { body: 'puts()', is_correct: false },
                    { body: 'write()', is_correct: false }
                  ]
                }
              ]
            }.to_json,
            tokens_used: 10,
            raw_payload: { 'provider' => 'openai' }
          }
        when /Lesson 2 of 2 title: If statements/
          {
            body: {
              questions: [
                {
                  body: 'Which keyword starts a conditional?',
                  topic: 'Control flow',
                  explanation: 'if starts a conditional.',
                  position: 1,
                  choices: [
                    { body: 'if', is_correct: true },
                    { body: 'loop', is_correct: false },
                    { body: 'case', is_correct: false },
                    { body: 'func', is_correct: false }
                  ]
                }
              ]
            }.to_json,
            tokens_used: 10,
            raw_payload: { 'provider' => 'openai' }
          }
        else
          raise "Unexpected prompt: #{args[:prompt]}"
        end
      end

      described_class.new(course: course, client: client, model_resolver: resolver).call

      expect(outline_prompts.first).to include('Required module titles:')
      expect(outline_prompts.first).to include('Introduction to Python Programming')
      expect(outline_prompts.first).to include('Control Structures and Operators')
      expect(course.course_modules.order(:position).pluck(:title)).to eq([
        'Introduction to Python Programming',
        'Control Structures and Operators'
      ])
    end

    it 'fills in missing required outline modules from course content when the model returns too few modules' do
      course.update!(course_content: <<~TEXT)
        Module 1: Introduction to Python Programming
        Module 2: Control Structures and Operators
      TEXT

      setting = create(:ai_model_setting, :active, environment: :test, model_name: 'gpt-4o-test')
      client = instance_double(Ai::Client)
      resolver = instance_double(Ai::ModelResolver, call: setting)
      allow(course).to receive(:broadcast_editor_update!)

      allow(client).to receive(:stream_curriculum) do |_args, &block|
        body = { title: 'Introduction to Python Programming', description: 'Intro module', position: 1 }.to_json
        block.call(body)
        { body: body, tokens_used: 12, raw_payload: { 'provider' => 'openai' } }
      end

      allow(client).to receive(:generate_curriculum) do |args|
        case args[:prompt]
        when /Module 1 of 2 title: Introduction to Python Programming/
          {
            body: {
              lessons: [
                {
                  title: 'Python setup',
                  body: detailed_lesson_body,
                  position: 1,
                  due_offset_days: 1
                }
              ]
            }.to_json,
            tokens_used: 18,
            raw_payload: { 'provider' => 'openai' }
          }
        when /Module 2 of 2 title: Control Structures and Operators/
          {
            body: {
              lessons: [
                {
                  title: 'If statements',
                  body: detailed_lesson_body,
                  position: 1,
                  due_offset_days: 1
                }
              ]
            }.to_json,
            tokens_used: 18,
            raw_payload: { 'provider' => 'openai' }
          }
        when /Lesson 1 of 2 title: Python setup/
          question_response('Which command prints text?', 'Syntax', 'print outputs text.')
        when /Lesson 2 of 2 title: If statements/
          question_response('Which keyword starts a conditional?', 'Control flow', 'if starts a conditional.')
        else
          raise "Unexpected prompt: #{args[:prompt]}"
        end
      end

      expect do
        described_class.new(course: course, client: client, model_resolver: resolver).call
      end.not_to raise_error

      expect(course.course_modules.order(:position).pluck(:title)).to eq([
        'Introduction to Python Programming',
        'Control Structures and Operators'
      ])
      expect(course.course_modules.second.description).to be_nil
    end

    it 'regenerates lesson bodies that are too short before persisting' do
      course.update!(course_content: 'Learn the basics of Python well enough to write and debug simple scripts.')

      setting = create(:ai_model_setting, :active, environment: :test, model_name: 'gpt-4o-test')
      client = instance_double(Ai::Client)
      resolver = instance_double(Ai::ModelResolver, call: setting)
      allow(course).to receive(:broadcast_editor_update!)

      allow(client).to receive(:stream_curriculum) do |_args, &block|
        body = { title: 'Foundations', description: 'Start with the basics.', position: 1 }.to_json
        block.call(body)
        { body: body, tokens_used: 12, raw_payload: { 'provider' => 'openai' } }
      end

      expect(client).to receive(:generate_curriculum).exactly(3).times do |args|
        if args[:prompt].include?('Rewrite this lesson body')
          {
            body: { body: detailed_lesson_body }.to_json,
            tokens_used: 22,
            raw_payload: { 'provider' => 'openai', 'mode' => 'lesson_rewrite' }
          }
        elsif args[:prompt].include?('Generate exam questions for exactly one lesson')
          {
            body: {
              questions: [
                {
                  body: 'What do you install first?',
                  topic: 'Setup',
                  explanation: 'Start with the runtime.',
                  position: 1,
                  choices: [
                    { body: 'Python', is_correct: true },
                    { body: 'Rails', is_correct: false },
                    { body: 'Docker only', is_correct: false },
                    { body: 'Nothing', is_correct: false }
                  ]
                }
              ]
            }.to_json,
            tokens_used: 10,
            raw_payload: { 'provider' => 'openai' }
          }
        else
          expect(args[:prompt]).to include('Do not generate exam questions in this step.')

          {
            body: {
              lessons: [
                {
                  title: 'Install Python',
                  body: 'Too short.',
                  position: 1,
                  due_offset_days: 1
                }
              ]
            }.to_json,
            tokens_used: 50,
            raw_payload: { 'provider' => 'openai' }
          }
        end
      end

      content = described_class.new(course: course, client: client, model_resolver: resolver).call

      expect(course.lessons.first.body).to eq(detailed_lesson_body)
      expect(content.tokens_used).to eq(94)
      expect(content.metadata['lesson_body_regenerations'].size).to eq(1)
    end

    it 'falls back to a synthesized lesson body when rewrites stay too short' do
      course.update!(course_content: 'Learn the basics of Python well enough to write and debug simple scripts.')

      setting = create(:ai_model_setting, :active, environment: :test, model_name: 'gpt-4o-test')
      client = instance_double(Ai::Client)
      resolver = instance_double(Ai::ModelResolver, call: setting)
      allow(course).to receive(:broadcast_editor_update!)

      allow(client).to receive(:stream_curriculum) do |_args, &block|
        body = { title: 'Foundations', description: 'Start with the basics.', position: 1 }.to_json
        block.call(body)
        { body: body, tokens_used: 12, raw_payload: { 'provider' => 'openai' } }
      end

      allow(client).to receive(:generate_curriculum).and_return(
        {
          body: {
            lessons: [
              {
                title: 'Install Python',
                body: 'Too short.',
                position: 1,
                due_offset_days: 1
              }
            ]
          }.to_json,
          tokens_used: 50,
          raw_payload: { 'provider' => 'openai' }
        },
        { body: { body: 'Still short.' }.to_json, tokens_used: 10, raw_payload: { 'provider' => 'openai' } },
        { body: { body: 'Still short again.' }.to_json, tokens_used: 10, raw_payload: { 'provider' => 'openai' } },
        question_response('What do you install first?', 'Setup', 'Start with the runtime.')
      )

      content = described_class.new(course: course, client: client, model_resolver: resolver).call

      expect(course.course_modules.order(:position).pluck(:title)).to eq(['Foundations'])
      expect(course.lessons.first.body).to include('Install Python sits inside the Foundations module')
      expect(content.metadata['lesson_body_fallbacks']).to eq([
        {
          'module_title' => 'Foundations',
          'lesson_title' => 'Install Python',
          'reason' => 'synthesized_after_short_regenerations'
        }
      ])
      expect(AiContent.where(cache_key: "curriculum:course:#{course.id}:v1")).to exist
    end

    it 'spreads lesson due dates across the full course duration' do
      course.update!(duration_days: 10, course_content: 'Learn the basics of Python well enough to write and debug simple scripts.')

      setting = create(:ai_model_setting, :active, environment: :test, model_name: 'gpt-4o-test')
      client = instance_double(Ai::Client)
      resolver = instance_double(Ai::ModelResolver, call: setting)
      allow(course).to receive(:broadcast_editor_update!)

      allow(client).to receive(:stream_curriculum) do |_args, &block|
        body = [
          { title: 'Foundations', description: 'Start with the basics.', position: 1 },
          { title: 'Control Flow', description: 'Make decisions in code.', position: 2 }
        ].map(&:to_json).join("\n")

        body.each_char.each_slice(30) { |slice| block.call(slice.join) }
        { body: body, tokens_used: 20, raw_payload: { 'provider' => 'openai' } }
      end

      allow(client).to receive(:generate_curriculum) do |args|
        case args[:prompt]
        when /Module 1 of 2 title: Foundations/
          {
            body: {
              lessons: [
                {
                  title: 'Install Python',
                  body: detailed_lesson_body,
                  position: 1,
                  due_offset_days: 1
                },
                {
                  title: 'Read simple expressions',
                  body: detailed_lesson_body,
                  position: 2,
                  due_offset_days: 1
                }
              ]
            }.to_json,
            tokens_used: 20,
            raw_payload: { 'provider' => 'openai' }
          }
        when /Module 2 of 2 title: Control Flow/
          {
            body: {
              lessons: [
                {
                  title: 'Use conditionals',
                  body: detailed_lesson_body,
                  position: 1,
                  due_offset_days: 2
                }
              ]
            }.to_json,
            tokens_used: 20,
            raw_payload: { 'provider' => 'openai' }
          }
        when /Lesson 1 of 3 title: Install Python/
          question_response('What do you install first?', 'Setup', 'Start with the runtime.')
        when /Lesson 2 of 3 title: Read simple expressions/
          question_response('What does 2 \+ 2 return\?', 'Expressions', 'It evaluates to four.')
        when /Lesson 3 of 3 title: Use conditionals/
          question_response('Which keyword starts a branch?', 'Conditionals', 'if starts a branch.')
        else
          raise "Unexpected prompt: #{args[:prompt]}"
        end
      end

      described_class.new(course: course, client: client, model_resolver: resolver).call

      due_offsets = course.course_modules.order(:position).flat_map do |course_module|
        course_module.lessons.order(:position).pluck(:due_offset_days)
      end

      expect(due_offsets).to eq([1, 6, 10])
    end

    it 'normalizes malformed AI choices to one correct answer' do
      course.update!(course_content: 'Module 1: Introduction to Python Programming')

      setting = create(:ai_model_setting, :active, environment: :test, model_name: 'gpt-4o-test')
      client = instance_double(Ai::Client)
      resolver = instance_double(Ai::ModelResolver, call: setting)
      allow(course).to receive(:broadcast_editor_update!)

      allow(client).to receive(:stream_curriculum) do |_args, &block|
        body = { title: 'Ignored by enforcement', description: 'Intro module', position: 1 }.to_json
        block.call(body)
        { body: body, tokens_used: 12, raw_payload: { 'provider' => 'openai' } }
      end

      allow(client).to receive(:generate_curriculum) do |args|
        if args[:prompt].include?('Generate exam questions for exactly one lesson')
          {
            body: {
              questions: [
                {
                  body: 'Which option is correct?',
                  topic: 'Syntax',
                  explanation: 'Only one choice should remain correct.',
                  position: 1,
                  choices: [
                    { body: 'Option A', is_correct: true },
                    { body: 'Option B', is_correct: true },
                    { body: 'Option C', is_correct: false },
                    { body: 'Option D', is_correct: false }
                  ]
                }
              ]
            }.to_json,
            tokens_used: 10,
            raw_payload: { 'provider' => 'openai' }
          }
        else
          {
            body: {
              lessons: [
                {
                  title: 'Python setup',
                  body: detailed_lesson_body,
                  position: 1,
                  due_offset_days: 1
                }
              ]
            }.to_json,
            tokens_used: 18,
            raw_payload: { 'provider' => 'openai' }
          }
        end
      end

      described_class.new(course: course, client: client, model_resolver: resolver).call

      expect(course.lessons.first.questions.first.choices.count(&:is_correct?)).to eq(1)
    end
  end

  def question_response(body, topic, explanation)
    {
      body: {
        questions: [
          {
            body: body,
            topic: topic,
            explanation: explanation,
            position: 1,
            choices: [
              { body: 'Correct', is_correct: true },
              { body: 'Incorrect 1', is_correct: false },
              { body: 'Incorrect 2', is_correct: false },
              { body: 'Incorrect 3', is_correct: false }
            ]
          }
        ]
      }.to_json,
      tokens_used: 10,
      raw_payload: { 'provider' => 'openai' }
    }
  end
end