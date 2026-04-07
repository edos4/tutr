class CourseModule < ApplicationRecord
  belongs_to :course, inverse_of: :course_modules
  has_many :lessons, -> { order(:position) }, foreign_key: :module_id, inverse_of: :course_module, dependent: :destroy

  validates :title, presence: true
  validates :position, presence: true, numericality: { only_integer: true, greater_than: 0 }, uniqueness: { scope: :course_id }
end