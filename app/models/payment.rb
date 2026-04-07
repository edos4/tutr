class Payment < ApplicationRecord
  enum :status, { succeeded: 0, failed: 1, refunded: 2 }, validate: true

  belongs_to :user, inverse_of: :payments
  belongs_to :subscription, optional: true, inverse_of: :payments

  validates :amount_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :currency, :provider, presence: true
end