RSpec.describe Ai::TutorService, type: :service do
  describe '#call' do
    let(:user) { create(:user, :student, plan: :free) }
    let(:lesson) { create(:lesson, body: 'Learn how associations map relationships.') }

    before do
      create(:student_weakness, user: user, topic: 'Active Record Associations', error_count: 4)
      create(:ai_model_setting, :active, provider: :openai, environment: :test, model_name: 'gpt-4o-mini', base_url: 'https://api.openai.com')
    end

    it 'builds context with lesson body and top weakness topics, stores a completed tutor log, and increments ai credits' do
      captured_request = nil
      stub_request(:post, 'https://api.openai.com/v1/chat/completions')
        .with do |request|
          captured_request = JSON.parse(request.body)
          true
        end
        .to_return(
          status: 200,
          body: {
            choices: [{ message: { content: 'Focus on who owns the foreign key first.' } }],
            usage: { total_tokens: 33 }
          }.to_json,
          headers: { 'Content-Type' => 'application/json' }
        )

      result = described_class.new(user: user, lesson: lesson, prompt_text: 'How do I reason about belongs_to?').call

      expect(result).to be_a(AiTutorLog)
      expect(result).to be_completed
      expect(result.response).to eq('Focus on who owns the foreign key first.')
      expect(user.reload.ai_credits_used).to eq(1)
      expect(captured_request.dig('messages', 0, 'content')).to include('programming tutor')
      expect(captured_request.dig('messages', 1, 'content')).to include('Learn how associations map relationships.')
      expect(captured_request.dig('messages', 1, 'content')).to include('Active Record Associations')
    end

    it 'handles API failure by marking the existing log failed and not incrementing credits' do
      log = create(:ai_tutor_log, user: user, lesson: lesson, prompt: 'Help me', status: :pending)
      stub_request(:post, 'https://api.openai.com/v1/chat/completions').to_return(status: 500, body: 'server error')

      result = described_class.new(user: user, lesson: lesson, prompt_text: 'Help me', log: log).call

      expect(result.reload).to be_failed
      expect(user.reload.ai_credits_used).to eq(0)
    end
  end
end