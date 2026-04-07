RSpec.describe Ai::CurriculumGenerator, type: :service do
  let(:course) { create(:course, creator: create(:user, :teacher)) }
  let(:fixture_body) { File.read(Rails.root.join('spec/fixtures/ai_responses/curriculum_response.json')) }

  describe '#call' do
    it 'builds a prompt with the course metadata and persists curriculum' do
      setting = create(:ai_model_setting, :active, environment: :test, model_name: 'gpt-4o-test')
      client = instance_double(Ai::Client)
      resolver = instance_double(Ai::ModelResolver, call: setting)

      expect(client).to receive(:generate_curriculum) do |args|
        expect(args[:prompt]).to include(course.title, course.outcome, course.target_goal, course.difficulty, course.duration_days.to_s)
        expect(args[:model_setting]).to eq(setting)

        {
          body: fixture_body,
          tokens_used: 144,
          raw_payload: { 'provider' => 'openai' }
        }
      end

      described_class.new(course: course, client: client, model_resolver: resolver).call

      expect(course.course_modules.count).to eq(2)
      expect(Lesson.where(module_id: course.course_modules).count).to eq(4)
      expect(AiContent.find_by(cache_key: "curriculum:course:#{course.id}:v1")).to have_attributes(model_used: 'gpt-4o-test', tokens_used: 144)
    end

    it 'skips the API call when cached content exists' do
      cached = create(:ai_content, cache_key: "curriculum:course:#{course.id}:v1")
      client = instance_double(Ai::Client)

      generator = described_class.new(course: course, client: client, model_resolver: instance_double(Ai::ModelResolver))

      expect(generator.call).to eq(cached)
    end

    it 'rolls back created records on parse failure' do
      setting = create(:ai_model_setting, :active, environment: :test)
      client = instance_double(Ai::Client, generate_curriculum: { body: 'not-json', tokens_used: 0, raw_payload: {} })
      resolver = instance_double(Ai::ModelResolver, call: setting)

      expect do
        described_class.new(course: course, client: client, model_resolver: resolver).call
      end.to raise_error(Ai::CurriculumGenerator::ParseError)

      expect(course.course_modules.count).to eq(0)
      expect(AiContent.where(cache_key: "curriculum:course:#{course.id}:v1")).to be_empty
    end
  end
end