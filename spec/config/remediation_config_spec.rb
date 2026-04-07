RSpec.describe RemediationConfig do
  describe '.threshold' do
    around do |example|
      original_env = ENV['REMEDIATION_THRESHOLD']
      original_config = Rails.application.config.remediation_threshold
      example.run
      ENV['REMEDIATION_THRESHOLD'] = original_env
      Rails.application.config.remediation_threshold = original_config
    end

    it 'defaults to 3' do
      ENV.delete('REMEDIATION_THRESHOLD')
      Rails.application.config.remediation_threshold = 3

      expect(described_class.threshold).to eq(3)
    end

    it 'uses the environment override when present' do
      ENV['REMEDIATION_THRESHOLD'] = '5'
      Rails.application.config.remediation_threshold = 3

      expect(described_class.threshold).to eq(5)
    end
  end
end