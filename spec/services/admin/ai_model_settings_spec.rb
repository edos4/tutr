RSpec.describe Admin::AiModelSettingsManager, type: :service do
  describe '#list' do
    it 'lists active and inactive settings by environment for super admins' do
      actor = create(:user, :super_admin)
      active_setting = create(:ai_model_setting, :active, environment: :test)
      inactive_setting = create(:ai_model_setting, environment: :test, active: false)

      result = described_class.new(actor: actor).list

      expect(result.map { |setting| setting[:id] }).to include(active_setting.id, inactive_setting.id)
    end

    it 'blocks non-super-admin users' do
      actor = create(:user, :admin)

      expect do
        described_class.new(actor: actor).list
      end.to raise_error(Admin::AiModelSettingsManager::NotAuthorizedError)
    end
  end

  describe '#activate!' do
    it 'activates one setting per environment and deactivates the previous active setting' do
      actor = create(:user, :super_admin)
      active_setting = create(:ai_model_setting, :active, environment: :test)
      inactive_setting = create(:ai_model_setting, environment: :test, active: false)

      described_class.new(actor: actor).activate!(setting_id: inactive_setting.id)

      expect(active_setting.reload.active).to be(false)
      expect(inactive_setting.reload.active).to be(true)
    end
  end
end