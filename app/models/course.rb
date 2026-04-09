class Course < ApplicationRecord
  after_update_commit :broadcast_editor_update!, if: :saved_change_to_generation_status?

  EDITOR_INCLUDES = { course_modules: { lessons: { questions: :choices } } }.freeze

  enum :target_goal, { build_saas: 0, get_job: 1, earn_income: 2 }, validate: true
  enum :difficulty, { beginner: 0, intermediate: 1, advanced: 2 }, validate: true
  enum :generation_status, { pending: 0, generating: 1, completed: 2, failed: 3 }, default: :pending, validate: true

  belongs_to :creator, class_name: 'User', foreign_key: :created_by_id, inverse_of: :courses
  has_many :course_modules, -> { order(:position) }, dependent: :destroy, inverse_of: :course
  has_many :lessons, through: :course_modules
  has_many :enrollments, dependent: :destroy, inverse_of: :course
  has_many :students, through: :enrollments, source: :user
  has_many :course_purchases, dependent: :destroy, inverse_of: :course
  has_many :purchasers, through: :course_purchases, source: :user
  has_many :certificates, dependent: :destroy, inverse_of: :course
  has_many :vouchers, dependent: :destroy, inverse_of: :course

  validates :title, :description, :course_content, :outcome, :duration_days, presence: true
  validates :target_goal, :difficulty, :generation_status, presence: true
  validates :duration_days, numericality: { only_integer: true, greater_than: 0 }

  scope :published, -> { where(published: true) }

  class << self
    def for_editor(id)
      course = includes(EDITOR_INCLUDES).find(id)
      preload_editor_coding_questions(course)
      course
    end

    private

    def preload_editor_coding_questions(course)
      lessons = course.course_modules.flat_map(&:lessons).select do |lesson|
        lesson.questions.any?(&:code_output?)
      end
      return if lessons.empty?

      ActiveRecord::Associations::Preloader.new(records: lessons, associations: :coding_questions).call
    end
  end

  def ai_draft_generating?
    generating?
  end

  def ai_draft_generation_phase
    return :idle unless ai_draft_generating?

    modules = course_modules.to_a
    return :outline if modules.empty?

    lessons = modules.flat_map(&:lessons)
    return :content if modules.any? { |course_module| course_module.lessons.empty? } || lessons.any? { |lesson| lesson.body.blank? }
    return :questions if lessons.any? { |lesson| lesson.questions.empty? }

    :finalizing
  end

  def ai_draft_generation_title
    case ai_draft_generation_phase
    when :outline
      'Generating Course Outline'
    when :content
      'Generating Lesson Content'
    when :questions
      'Generating Exam Questions'
    when :finalizing
      'Finalizing AI Draft'
    else
      generation_status.humanize
    end
  end

  def ai_draft_generation_description
    case ai_draft_generation_phase
    when :outline
      'Mapping the course structure from the course content before lessons are written.'
    when :content
      'Modules are visible now. Lesson content is being generated and will appear module by module.'
    when :questions
      'Lesson content is ready. Exam questions are being generated and will appear lesson by lesson.'
    when :finalizing
      'Finishing the draft and syncing the latest lesson schedule.'
    else
      generation_status.humanize
    end
  end

  def broadcast_editor_update!
    Turbo::StreamsChannel.broadcast_replace_to(
      [self, :editor],
      target: ActionView::RecordIdentifier.dom_id(self, :editor_root),
      partial: 'admin/courses/editor_root',
      locals: { course: self.class.for_editor(id) }
    )
  end

  private
end