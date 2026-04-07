module Billing
  class PlanEnforcer
    def initialize(user:, course: nil, enrollment: nil)
      @user = user
      @course = course
      @enrollment = enrollment
    end

    def call
      return denied('Sign in to continue') if @user.nil?
      return accessible if active_subscription_access?
      return accessible if individual_course_purchase_access?
      return accessible if enrollment_paid_access?
      return accessible if legacy_plan_access?

      denied('Upgrade your plan or purchase access to continue beyond preview lessons')
    end

    def self.active_plan_for(user)
      return 'free' if user.nil?
      return user.plan if user.admin? || user.super_admin? || user.teacher?

      subscription = user.subscriptions.active.order(current_period_end: :desc).first
      subscription&.plan || user.plan
    end

    def self.sync_user_plan!(user)
      return if user.nil?
      return user.plan if user.admin? || user.super_admin? || user.teacher?

      desired_plan = active_plan_for(user)
      user.update!(plan: desired_plan) if user.plan != desired_plan
      desired_plan
    end

    private

    def active_subscription_access?
      @user.subscriptions.active.exists?
    end

    def individual_course_purchase_access?
      @course.present? && @user.course_purchases.exists?(course: @course)
    end

    def enrollment_paid_access?
      @enrollment&.paid?
    end

    def legacy_plan_access?
      @user.pro? || @user.enterprise?
    end

    def accessible
      { accessible: true, reason: nil }
    end

    def denied(reason)
      { accessible: false, reason: reason }
    end
  end
end