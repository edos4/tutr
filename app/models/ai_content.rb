class AiContent < ApplicationRecord
  def self.dangerous_attribute_method?(name)
    return false if name.to_s == 'cache_key'

    super
  end

  enum :content_type, { curriculum: 0, remediation: 1, tutor_response: 2, explanation: 3, summary: 4 }, validate: true

  validates :cache_key, presence: true, uniqueness: true
  validates :body, :content_type, presence: true
end