RSpec.describe Ai::RemediationEngine, type: :service do
  describe '#call' do
    let(:student) { create(:user, :student) }
    let(:topic) { 'Routing Basics' }
    let(:course) { create(:course, :published) }
    let(:course_module) { create(:course_module, course: course) }
    let(:lesson) { create(:lesson, course_module: course_module, title: 'Routing Deep Dive', body: 'Learn nested routes and helper naming.') }
    let!(:question) { create(:question, lesson: lesson, topic: topic, body: 'Which helper builds the lesson path?') }
    let(:setting) { create(:ai_model_setting, :active, provider: :openai, environment: :test, model_name: 'gpt-4o-mini', base_url: 'https://api.openai.com') }

    before do
      setting
    end

    it 'returns cached content when the cache key already exists' do
      create(:student_weakness, user: student, topic: topic, error_count: 3)
      create(:ai_content,
             cache_key: described_class.cache_key_for(user_id: student.id, topic: topic, error_count: 3),
             content_type: :remediation,
             body: '{"explanation":"cached"}')

      result = described_class.new(user_id: student.id, topic: topic).call

      expect(result).to eq('{"explanation":"cached"}')
      expect(a_request(:post, 'https://api.openai.com/v1/chat/completions')).not_to have_been_made
    end

    it 'calls the active provider when no cache exists and stores the result' do
      create(:student_weakness, user: student, topic: topic, error_count: 3)
      stub = stub_request(:post, 'https://api.openai.com/v1/chat/completions')
             .to_return(
               status: 200,
               body: {
                 choices: [{ message: { content: '{"explanation":"Try path helpers first.","worked_examples":["example"],"practice_questions":["question"]}' } }],
                 usage: { total_tokens: 55 }
               }.to_json,
               headers: { 'Content-Type' => 'application/json' }
             )

      result = described_class.new(user_id: student.id, topic: topic).call
      ai_content = AiContent.find_by!(cache_key: described_class.cache_key_for(user_id: student.id, topic: topic, error_count: 3))

      expect(stub).to have_been_requested
      expect(result).to include('Try path helpers first.')
      expect(ai_content.content_type).to eq('remediation')
      expect(ai_content.model_used).to eq('gpt-4o-mini')
    end

    it 'includes a version in the cache key based on threshold multiples' do
      expect(described_class.cache_key_for(user_id: student.id, topic: topic, error_count: 2)).to end_with(':v0')
      expect(described_class.cache_key_for(user_id: student.id, topic: topic, error_count: 3)).to end_with(':v1')
      expect(described_class.cache_key_for(user_id: student.id, topic: topic, error_count: 6)).to end_with(':v2')
    end

    it 'does not trigger below the threshold' do
      create(:student_weakness, user: student, topic: topic, error_count: 2)

      result = described_class.new(user_id: student.id, topic: topic).call

      expect(result).to be_nil
    end

    it 'builds a prompt containing the topic name and lesson context' do
      create(:student_weakness, user: student, topic: topic, error_count: 3)
      captured_prompt = nil
      client = instance_double(Ai::Client)
      allow(client).to receive(:generate_curriculum) do |prompt:, model_setting:|
        captured_prompt = prompt
        { body: '{"explanation":"ok"}', tokens_used: 10, raw_payload: { 'ok' => true } }
      end

      described_class.new(user_id: student.id, topic: topic, client: client).call

      expect(captured_prompt).to include('Topic: Routing Basics')
      expect(captured_prompt).to include('Routing Deep Dive')
      expect(captured_prompt).to include('Which helper builds the lesson path?')
    end

    it 'handles API failures gracefully and returns nil' do
      create(:student_weakness, user: student, topic: topic, error_count: 3)
      stub_request(:post, 'https://api.openai.com/v1/chat/completions').to_return(status: 500, body: 'server error')

      result = described_class.new(user_id: student.id, topic: topic).call

      expect(result).to be_nil
    end
  end
end