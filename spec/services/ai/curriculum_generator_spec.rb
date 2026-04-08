RSpec.describe Ai::CurriculumGenerator, type: :service do
  let(:course) { create(:course, creator: create(:user, :teacher)) }
  let(:fixture_body) { File.read(Rails.root.join('spec/fixtures/ai_responses/curriculum_response.json')) }
  let(:streamed_body) do
    [
      {
        title: 'Outcome Mapping',
        description: 'Define the transformation, delivery path, and proof points.',
        position: 1,
        lessons: [
          {
            title: 'Clarify the promised result',
            body: 'State the concrete result the learner will own when the course is complete.',
            position: 1,
            due_offset_days: 1,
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
          }
        ]
      },
      {
        title: 'Delivery Loop',
        description: 'Turn the promised result into execution steps and feedback loops.',
        position: 2,
        lessons: [
          {
            title: 'Implement the first deliverable',
            body: 'Build the smallest piece of the outcome that creates visible progress.',
            position: 1,
            due_offset_days: 3,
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
          }
        ]
      }
    ].map { |module_payload| module_payload.to_json }.join("\n")
  end

  describe '#call' do
    it 'builds a prompt with the course metadata and persists curriculum' do
      course.update!(description: 'Start with setup, variables, and control flow. End with enough practice to write basic Python scripts.')

      setting = create(:ai_model_setting, :active, environment: :test, model_name: 'gpt-4o-test')
      client = instance_double(Ai::Client)
      resolver = instance_double(Ai::ModelResolver, call: setting)
      allow(course).to receive(:broadcast_editor_update!)

      expect(client).to receive(:stream_curriculum) do |args, &block|
        expect(args[:prompt]).to include(course.title, course.outcome, course.description, course.target_goal, course.difficulty, course.duration_days.to_s)
        expect(args[:prompt]).to include('Treat the provided course description as authoritative')
        expect(args[:prompt]).to include('generate one module for each listed item and preserve their order')
        expect(args[:model_setting]).to eq(setting)

        streamed_body.each_char.each_slice(24) do |slice|
          block.call(slice.join)
        end

        {
          body: streamed_body,
          tokens_used: 144,
          raw_payload: { 'provider' => 'openai' }
        }
      end

      described_class.new(course: course, client: client, model_resolver: resolver).call

      expect(course.course_modules.count).to eq(2)
      expect(Lesson.where(module_id: course.course_modules).count).to eq(2)
      expect(AiContent.find_by(cache_key: "curriculum:course:#{course.id}:v1")).to have_attributes(model_used: 'gpt-4o-test', tokens_used: 144)
      expect(course).to have_received(:broadcast_editor_update!).exactly(3).times
    end

    it 'skips the API call when cached content exists' do
      cached = create(:ai_content, cache_key: "curriculum:course:#{course.id}:v1")
      client = instance_double(Ai::Client)

      generator = described_class.new(course: course, client: client, model_resolver: instance_double(Ai::ModelResolver))

      expect(generator.call).to eq(cached)
    end

    it 'rolls back created records on parse failure' do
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

    it 'generates each required module listed in the description explicitly' do
      course.update!(description: <<~TEXT)
        Module 1: Introduction to Python Programming
        Module 2: Control Structures and Operators
      TEXT

      setting = create(:ai_model_setting, :active, environment: :test, model_name: 'gpt-4o-test')
      client = instance_double(Ai::Client)
      resolver = instance_double(Ai::ModelResolver, call: setting)
      prompts = []
      allow(course).to receive(:broadcast_editor_update!)

      allow(client).to receive(:stream_curriculum) do |args, &block|
        prompts << args[:prompt]

        body = if prompts.size == 1
          {
            title: 'Ignored by enforcement',
            description: 'Intro module',
            position: 99,
            lessons: [
              {
                title: 'Python setup',
                body: 'Install Python.',
                position: 1,
                due_offset_days: 1,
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
              }
            ]
          }.to_json
        else
          {
            title: 'Also ignored by enforcement',
            description: 'Control flow module',
            position: 42,
            lessons: [
              {
                title: 'If statements',
                body: 'Learn branching.',
                position: 1,
                due_offset_days: 1,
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
              }
            ]
          }.to_json
        end

        block.call(body)
        { body:, tokens_used: 20, raw_payload: { 'provider' => 'openai' } }
      end

      described_class.new(course: course, client: client, model_resolver: resolver).call

      expect(prompts.size).to eq(2)
      expect(prompts.first).to include('Required module 1 of 2:')
      expect(prompts.first).to include('Introduction to Python Programming')
      expect(prompts.second).to include('Required module 2 of 2:')
      expect(prompts.second).to include('Control Structures and Operators')
      expect(course.course_modules.order(:position).pluck(:title)).to eq([
        'Introduction to Python Programming',
        'Control Structures and Operators'
      ])
    end

    it 'normalizes malformed AI choices to one correct answer' do
      course.update!(description: <<~TEXT)
        Module 1: Introduction to Python Programming
      TEXT

      setting = create(:ai_model_setting, :active, environment: :test, model_name: 'gpt-4o-test')
      client = instance_double(Ai::Client)
      resolver = instance_double(Ai::ModelResolver, call: setting)
      allow(course).to receive(:broadcast_editor_update!)

      allow(client).to receive(:stream_curriculum) do |_args, &block|
        body = {
          title: 'Ignored by enforcement',
          description: 'Intro module',
          position: 1,
          lessons: [
            {
              title: 'Python setup',
              body: 'Install Python.',
              position: 1,
              due_offset_days: 1,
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
            }
          ]
        }.to_json

        block.call(body)
        { body:, tokens_used: 20, raw_payload: { 'provider' => 'openai' } }
      end

      described_class.new(course: course, client: client, model_resolver: resolver).call

      expect(course.lessons.first.questions.first.choices.count(&:is_correct?)).to eq(1)
    end
  end
end