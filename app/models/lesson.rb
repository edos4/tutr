class Lesson < ApplicationRecord
  belongs_to :course_module, class_name: 'CourseModule', foreign_key: :module_id, inverse_of: :lessons
  has_many :questions, -> { order(:position, :id) }, dependent: :destroy, inverse_of: :lesson
  has_many :coding_questions, dependent: :destroy, inverse_of: :lesson
  has_many :lesson_progresses, dependent: :destroy, inverse_of: :lesson
  has_many :ai_tutor_logs, dependent: :nullify, inverse_of: :lesson
  has_many :difficulty_adjustments, dependent: :destroy, inverse_of: :lesson

  validates :title, presence: true
  validates :position, presence: true, numericality: { only_integer: true, greater_than: 0 }, uniqueness: { scope: :module_id }

  scope :previews, -> { where(is_preview: true) }
end