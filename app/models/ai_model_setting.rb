class AiModelSetting < ApplicationRecord
  def self.dangerous_attribute_method?(name)
    return false if name.to_s == 'model_name'

    super
  end

  enum :provider, { openai: 0, ollama: 1 }, validate: true
  enum :environment, { development: 0, test: 1, staging: 2, production: 3 }, validate: true

  belongs_to :updated_by, class_name: 'User', foreign_key: :updated_by_id, inverse_of: false

  validates :provider, :model_name, :environment, presence: true
  validate :single_active_setting_per_environment, if: :active?

  scope :active, -> { where(active: true) }

  private

  def single_active_setting_per_environment
    existing = self.class.active.where(environment: environment).where.not(id: id)
    return unless existing.exists?

    errors.add(:active, 'allows only one active model per environment')
  end
end