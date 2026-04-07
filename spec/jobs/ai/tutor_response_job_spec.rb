RSpec.describe Ai::TutorResponseJob, type: :job do
  describe '#perform' do
    let(:log) { create(:ai_tutor_log, status: :pending) }

    it 'is enqueued on the critical queue' do
      expect do
        described_class.perform_later(log.id)
      end.to have_enqueued_job(described_class).with(log.id).on_queue('critical')
    end

    it 'calls TutorService and updates the log to completed' do
      log.update!(status: :completed, response: 'Guidance', tokens_used: 12, completed_at: Time.current)
      service = instance_double(Ai::TutorService, call: log)
      expect(Ai::TutorService).to receive(:new).with(user: log.user, lesson: log.lesson, prompt_text: log.prompt, log: log).and_return(service)

      described_class.perform_now(log.id)

      expect(log.reload.status).to eq('completed')
    end

    it 'sets the log failed on error' do
      allow(Ai::TutorService).to receive(:new).and_raise(StandardError, 'boom')

      expect do
        described_class.perform_now(log.id)
      end.to raise_error(StandardError, 'boom')

      expect(log.reload).to be_failed
    end
  end
end