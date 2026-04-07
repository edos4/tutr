module Admin
  class VoucherManager
    class NotAuthorizedError < StandardError; end

    def initialize(actor:)
      @actor = actor
    end

    def list(course_id: nil)
      authorize!

      scope = Voucher.includes(:course).order(active: :desc, id: :asc)
      scope = scope.where(course_id: course_id) if course_id.present?
      scope.map do |voucher|
        {
          id: voucher.id,
          code: voucher.code,
          active: voucher.active,
          course_id: voucher.course_id,
          redemptions_count: voucher.redemptions_count,
          max_redemptions: voucher.max_redemptions,
          expires_at: voucher.expires_at
        }
      end
    end

    def create!(params:)
      authorize!

      course = Course.find(params.fetch(:course_id))
      raise NotAuthorizedError, 'You are not authorized to manage vouchers for this course' unless @actor.can_manage_course?(course)

      Voucher.create!(
        course: course,
        code: params.fetch(:code),
        active: params.fetch(:active, true),
        max_redemptions: params[:max_redemptions],
        expires_at: params[:expires_at],
        metadata: params[:metadata] || {},
        created_by: @actor
      )
    end

    private

    def authorize!
      raise NotAuthorizedError, 'You are not authorized to manage vouchers' unless @actor&.admin_level?
    end
  end
end