class Lesson < ApplicationRecord
  belongs_to :course_module, class_name: 'CourseModule', foreign_key: :module_id, inverse_of: :lessons

  validates :title, presence: true
  validates :position, presence: true, numericality: { only_integer: true, greater_than: 0 }, uniqueness: { scope: :module_id }

  scope :previews, -> { where(is_preview: true) }
end