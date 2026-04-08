RSpec.describe Ai::Client, type: :service do
  describe '#generate_curriculum' do
    let(:client) { described_class.new }

    it 'sends the correct request shape for OpenAI' do
      setting = create(:ai_model_setting, :active, provider: :openai, environment: :test, model_name: 'gpt-4o-test', base_url: 'https://api.openai.com')
      stub = stub_request(:post, 'https://api.openai.com/v1/chat/completions')
             .with { |request| request.headers['Authorization'] == 'Bearer test-openai-key' }
             .to_return(
               status: 200,
               body: {
                 choices: [{ message: { content: '{"modules":[]}' } }],
                 usage: { total_tokens: 88 }
               }.to_json,
               headers: { 'Content-Type' => 'application/json' }
             )

      result = client.generate_curriculum(prompt: 'Generate a curriculum', model_setting: setting)

      expect(stub).to have_been_requested
      expect(result[:body]).to eq('{"modules":[]}')
      expect(result[:tokens_used]).to eq(88)
    end

    it 'supports the Ollama request shape' do
      setting = create(:ai_model_setting, :ollama, :active, environment: :test, base_url: 'http://127.0.0.1:11434')
      stub = stub_request(:post, 'http://127.0.0.1:11434/api/generate')
             .to_return(
               status: 200,
               body: {
                 response: '{"modules":[]}',
                 eval_count: 21,
                 prompt_eval_count: 13
               }.to_json,
               headers: { 'Content-Type' => 'application/json' }
             )

      result = client.generate_curriculum(prompt: 'Generate a curriculum', model_setting: setting)

      expect(stub).to have_been_requested
      expect(result[:tokens_used]).to eq(34)
    end

    it 'retries transient 5xx errors' do
      setting = create(:ai_model_setting, :active, provider: :openai, environment: :test, base_url: 'https://api.openai.com')
      stub_request(:post, 'https://api.openai.com/v1/chat/completions')
        .to_return({ status: 500, body: 'server error' },
                   { status: 200, body: { choices: [{ message: { content: '{"modules":[]}' } }], usage: { total_tokens: 10 } }.to_json })

      result = client.generate_curriculum(prompt: 'Retry test', model_setting: setting)

      expect(result[:body]).to eq('{"modules":[]}')
      expect(a_request(:post, 'https://api.openai.com/v1/chat/completions')).to have_been_made.twice
    end

    it 'raises after persistent failures' do
      setting = create(:ai_model_setting, :active, provider: :openai, environment: :test, base_url: 'https://api.openai.com')
      stub_request(:post, 'https://api.openai.com/v1/chat/completions').to_return(status: 500, body: 'server error')

      expect do
        client.generate_curriculum(prompt: 'Failure test', model_setting: setting)
      end.to raise_error(Ai::Client::RequestFailedError)

      expect(a_request(:post, 'https://api.openai.com/v1/chat/completions')).to have_been_made.times(3)
    end
  end

  describe '#stream_curriculum' do
    let(:client) { described_class.new }

    it 'streams newline-delimited JSON from Ollama responses' do
      setting = create(:ai_model_setting, :ollama, :active, environment: :test, base_url: 'http://127.0.0.1:11434')
      streamed_chunks = []
      stub = stub_request(:post, 'http://127.0.0.1:11434/api/generate')
             .with { |request| JSON.parse(request.body)['stream'] == true }
             .to_return(
               status: 200,
               body: [
                 { response: '{"title":"Module 1"', done: false }.to_json,
                 { response: ',"position":1,"lessons":[]}' + "\n", done: false }.to_json,
                 { response: '', done: true, eval_count: 21, prompt_eval_count: 13 }.to_json
               ].join("\n"),
               headers: { 'Content-Type' => 'application/json' }
             )

      result = client.stream_curriculum(prompt: 'Generate a curriculum', model_setting: setting) do |chunk|
        streamed_chunks << chunk
      end

      expect(stub).to have_been_requested
      expect(streamed_chunks.join).to include('"title":"Module 1"')
      expect(result[:body]).to eq(streamed_chunks.join)
      expect(result[:tokens_used]).to eq(34)
      expect(result[:raw_payload]).to include('streamed' => true, 'provider' => 'ollama')
    end

    it 'streams SSE content from OpenAI responses' do
      setting = create(:ai_model_setting, :active, provider: :openai, environment: :test, model_name: 'gpt-4o-test', base_url: 'https://api.openai.com')
      streamed_chunks = []
      stub = stub_request(:post, 'https://api.openai.com/v1/chat/completions')
             .with do |request|
               payload = JSON.parse(request.body)
               request.headers['Authorization'] == 'Bearer test-openai-key' && payload['stream'] == true
             end
             .to_return(
               status: 200,
               body: [
                 'data: ' + { choices: [{ delta: { content: '{"title":"Module 1"' } }] }.to_json,
                 '',
                 'data: ' + { choices: [{ delta: { content: ',"position":1,"lessons":[]}\n' } }] }.to_json,
                 '',
                 'data: ' + { choices: [{ delta: {}, finish_reason: 'stop' }], usage: { total_tokens: 88 } }.to_json,
                 '',
                 'data: [DONE]',
                 ''
               ].join("\n"),
               headers: { 'Content-Type' => 'text/event-stream' }
             )

      result = client.stream_curriculum(prompt: 'Generate a curriculum', model_setting: setting) do |chunk|
        streamed_chunks << chunk
      end

      expect(stub).to have_been_requested
      expect(streamed_chunks.join).to include('"title":"Module 1"')
      expect(result[:body]).to eq(streamed_chunks.join)
      expect(result[:tokens_used]).to eq(88)
      expect(result[:raw_payload]).to include('streamed' => true, 'provider' => 'openai')
    end
  end
end