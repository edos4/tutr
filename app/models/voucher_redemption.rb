class VoucherRedemption < ApplicationRecord
  belongs_to :voucher, counter_cache: :redemptions_count, inverse_of: :voucher_redemptions
  belongs_to :user, inverse_of: :voucher_redemptions
  belongs_to :enrollment, inverse_of: :voucher_redemption

  validates :redeemed_at, presence: true
  validates :voucher_id, uniqueness: { scope: :user_id }
  validates :enrollment_id, uniqueness: true
end