RSpec.describe Ai::ModelResolver, type: :service do
  describe '#call' do
    it 'returns the active setting for the current environment' do
      setting = create(:ai_model_setting, :active, environment: :test)

      resolved = described_class.new(environment: :test).call

      expect(resolved).to eq(setting)
    end

    it 'raises when no active model is configured' do
      expect do
        described_class.new(environment: :test).call
      end.to raise_error(Ai::ModelResolver::MissingActiveModelError)
    end

    it 'resolves the development ollama fallback when enabled' do
      resolved = described_class.new(environment: :development, fallback_enabled: true).call

      expect(resolved).to be_ollama
      expect(resolved.model_name).to eq('gemma4:e4b')
    end
  end
end