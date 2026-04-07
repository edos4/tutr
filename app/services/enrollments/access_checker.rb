module Enrollments
  class AccessChecker
    def initialize(user:, course: nil, lesson: nil)
      @user = user
      @course = course || lesson&.course_module&.course
      @lesson = lesson
    end

    def call
      return accessible if manager_access?
      return accessible if preview_access?
      return denied('Sign in to access this lesson') if @user.nil?

      enrollment = Enrollment.find_by(user: @user, course: @course)
      return denied('Enroll in this course to continue') if enrollment.nil?
      return denied('Your enrollment is paused. Resume it to continue.') if enrollment.paused? || enrollment.dropped?

      billing_result = Billing::PlanEnforcer.new(user: @user, course: @course, enrollment: enrollment).call
      return accessible if billing_result[:accessible]

      denied('Upgrade your plan or purchase access to continue beyond preview lessons')
    end

    private

    def manager_access?
      @user&.can_manage_course?(@course)
    end

    def preview_access?
      @lesson&.is_preview?
    end

    def accessible
      { accessible: true, reason: nil }
    end

    def denied(reason)
      { accessible: false, reason: reason }
    end
  end
end