class Subscription < ApplicationRecord
  enum :plan, { pro: 0, enterprise: 1 }, validate: true
  enum :status, { active: 0, past_due: 1, canceled: 2, trialing: 3 }, validate: true

  belongs_to :user, inverse_of: :subscriptions
  has_many :payments, dependent: :nullify, inverse_of: :subscription

  validates :provider, presence: true

  scope :active, -> { where(status: statuses[:active]).where('current_period_end > ?', Time.current) }

  def active?
    status == 'active' && current_period_end.present? && current_period_end > Time.current
  end
end