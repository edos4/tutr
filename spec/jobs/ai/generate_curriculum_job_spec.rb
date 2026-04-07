RSpec.describe Ai::GenerateCurriculumJob, type: :job do
  describe '#perform' do
    let(:course) { create(:course) }

    it 'is enqueued on the default queue' do
      expect do
        described_class.perform_later(course.id)
      end.to have_enqueued_job(described_class).with(course.id).on_queue('default')
    end

    it 'calls the curriculum generator and marks the course completed' do
      generator = instance_double(Ai::CurriculumGenerator, call: true)

      expect(Ai::CurriculumGenerator).to receive(:new).with(course: course).and_return(generator)

      perform_enqueued_jobs do
        described_class.perform_later(course.id)
      end

      expect(course.reload.generation_status).to eq('completed')
    end

    it 'marks the course failed when generation errors' do
      generator = instance_double(Ai::CurriculumGenerator)
      allow(generator).to receive(:call).and_raise(StandardError, 'boom')
      allow(Ai::CurriculumGenerator).to receive(:new).and_return(generator)

      described_class.perform_now(course.id) rescue nil

      expect(course.reload.generation_status).to eq('failed')
    end
  end
end