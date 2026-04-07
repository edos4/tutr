RSpec.describe Ai::RemediateWeaknessJob, type: :job do
  describe '#perform' do
    let(:user) { create(:user, :student) }
    let(:topic) { 'Routing Basics' }

    it 'is enqueued on the default queue' do
      expect do
        described_class.perform_later(user.id, topic)
      end.to have_enqueued_job(described_class).with(user.id, topic).on_queue('default')
    end

    it 'calls the remediation engine with the correct args' do
      engine = instance_double(Ai::RemediationEngine, call: true)
      expect(Ai::RemediationEngine).to receive(:new).with(user_id: user.id, topic: topic).and_return(engine)

      described_class.perform_now(user.id, topic)
    end

    it 'retries up to 2 times on failure and logs when exhausted' do
      engine = instance_double(Ai::RemediationEngine)
      call_count = 0
      allow(engine).to receive(:call) do
        call_count += 1
        raise StandardError, 'boom'
      end
      allow(Ai::RemediationEngine).to receive(:new).and_return(engine)
      expect(Rails.logger).to receive(:error).with(/RemediateWeaknessJob exhausted retries/)

      described_class.perform_now(user.id, topic)

      expect(call_count).to eq(3)
    end
  end
end