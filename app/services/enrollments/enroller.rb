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
        apply_voucher!(enrollment)
        Dashboard::CacheInvalidator.invalidate!(@user)
        enrollment
      end
    rescue KeyError
      raise EnrollmentError, 'Goal is required'
    rescue Enrollments::VoucherRedeemer::VoucherError => error
      raise EnrollmentError, error.message
    rescue ActiveRecord::RecordInvalid => error
      raise EnrollmentError, error.record.errors.full_messages.to_sentence
    end

    private

    def apply_voucher!(enrollment)
      return if @params[:voucher_code].blank?

      Enrollments::VoucherRedeemer.new(
        user: @user,
        course: @course,
        enrollment: enrollment,
        voucher_code: @params[:voucher_code]
      ).call
    end
  end
end