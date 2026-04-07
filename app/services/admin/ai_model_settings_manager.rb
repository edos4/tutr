module Admin
  class AiModelSettingsManager
    class NotAuthorizedError < StandardError; end

    def initialize(actor:)
      @actor = actor
    end

    def list
      authorize!

      AiModelSetting.order(:environment, { active: :desc }, :provider, :id).map do |setting|
        {
          id: setting.id,
          provider: setting.provider,
          model_name: setting.model_name,
          base_url: setting.base_url,
          environment: setting.environment,
          active: setting.active
        }
      end
    end

    def activate!(setting_id:)
      authorize!

      setting = AiModelSetting.find(setting_id)
      AiModelSetting.transaction do
        AiModelSetting.where(environment: setting.environment).update_all(active: false)
        setting.update!(active: true, updated_by: @actor)
      end
      setting
    end

    private

    def authorize!
      raise NotAuthorizedError, 'Only super admins can manage AI model settings' unless @actor&.super_admin?
    end
  end
end