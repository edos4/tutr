module Enrollments
  class Enroller
    class EnrollmentError < StandardError; end

    def initialize(user:, course:, params:)
      @user = user
      @course = course
      @params = params.to_h.symbolize_keys
    end

    def call
      raise EnrollmentError, 'Course must be published before enrollment' unless @course.published?
      raise EnrollmentError, 'You are already enrolled in this course' if Enrollment.exists?(user: @user, course: @course)

      Enrollment.transaction do
        enrollment = Enrollment.create!(
          user: @user,
          course: @course,
          goal: @params.fetch(:goal),
          enrolled_at: Time.current,
          status: :active,
          paid: false
        )

        Progress::Initializer.new(enrollment: enrollment).call
        enrollment
      end
    rescue KeyError
      raise EnrollmentError, 'Goal is required'
    rescue ActiveRecord::RecordInvalid => error
      raise EnrollmentError, error.record.errors.full_messages.to_sentence
    end
  end
end