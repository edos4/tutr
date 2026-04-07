class Certificate < ApplicationRecord
  enum :status, { pending: 0, issued: 1, failed: 2 }, default: :pending, validate: true

  belongs_to :user, inverse_of: :certificates
  belongs_to :course, inverse_of: :certificates

  validates :provider, presence: true
  validates :certificate_uid, presence: true, uniqueness: true
  validates :user_id, uniqueness: { scope: :course_id }

  before_validation :assign_certificate_uid, on: :create

  private

  def assign_certificate_uid
    self.certificate_uid ||= SecureRandom.uuid
  end
end