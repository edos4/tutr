class PaymentGatewaySetting < ApplicationRecord
  enum :provider, { stripe: 0, paymongo: 1 }, validate: true
  enum :environment, { development: 0, test: 1, staging: 2, production: 3 }, validate: true

  belongs_to :updated_by, class_name: 'User', foreign_key: :updated_by_id, inverse_of: :payment_gateway_settings

  validates :tenant_key, :provider, :environment, presence: true
  validates :provider, uniqueness: { scope: %i[tenant_key environment] }
  validate :single_active_setting_per_scope, if: :active?

  scope :active, -> { where(active: true) }

  private

  def single_active_setting_per_scope
    existing = self.class.active.where(tenant_key: tenant_key, environment: environment).where.not(id: id)
    return unless existing.exists?

    errors.add(:active, 'allows only one active payment gateway per tenant and environment')
  end
end