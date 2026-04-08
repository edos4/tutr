RSpec.describe Admin::CourseDraftGenerator do
  let(:admin) { create(:user, :admin) }
  let(:course) { create(:course) }

  describe '#call' do
    it 'uses a fresh curriculum version and marks generation completed' do
      AiContent.create!(cache_key: "curriculum:course:#{course.id}:v1", content_type: :curriculum, body: '{"modules":[]}', metadata: {})
      AiContent.create!(cache_key: "curriculum:course:#{course.id}:v2", content_type: :curriculum, body: '{"modules":[]}', metadata: {})

      generator_instance = instance_double(Ai::CurriculumGenerator, call: true)
      generator_class = class_double(Ai::CurriculumGenerator).as_stubbed_const
      allow(generator_class).to receive(:new).and_return(generator_instance)

      described_class.new(course: course, actor: admin, curriculum_generator: generator_class).call

      expect(generator_class).to have_received(:new).with(course: course, version: 3)
      expect(course.reload.generation_status).to eq('completed')
      expect(course).not_to be_published
    end

    it 'marks the course as failed when generation raises' do
      generator_instance = instance_double(Ai::CurriculumGenerator)
      generator_class = class_double(Ai::CurriculumGenerator).as_stubbed_const
      allow(generator_class).to receive(:new).and_return(generator_instance)
      allow(generator_instance).to receive(:call).and_raise(StandardError, 'generation failed')

      expect do
        described_class.new(course: course, actor: admin, curriculum_generator: generator_class).call
      end.to raise_error(StandardError, 'generation failed')

      expect(course.reload.generation_status).to eq('failed')
    end
  end
end