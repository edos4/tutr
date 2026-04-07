class Voucher < ApplicationRecord
  belongs_to :course, inverse_of: :vouchers
  belongs_to :created_by, class_name: 'User', inverse_of: :created_vouchers

  has_many :voucher_redemptions, dependent: :destroy, inverse_of: :voucher

  validates :code, presence: true, uniqueness: true

  before_validation :normalize_code

  scope :active, lambda {
    where(active: true).where('expires_at IS NULL OR expires_at > ?', Time.current)
  }

  def redeemable?
    return false unless active?
    return false if expires_at.present? && expires_at <= Time.current
    return true if max_redemptions.blank?

    redemptions_count < max_redemptions
  end

  private

  def normalize_code
    self.code = code.to_s.strip.upcase
  end
end