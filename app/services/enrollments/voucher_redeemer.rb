module Enrollments
  class VoucherRedeemer
    class VoucherError < StandardError; end

    def initialize(user:, course:, enrollment:, voucher_code:)
      @user = user
      @course = course
      @enrollment = enrollment
      @voucher_code = voucher_code.to_s.strip.upcase
    end

    def call
      raise VoucherError, 'Voucher code is required' if @voucher_code.blank?

      voucher = Voucher.find_by(code: @voucher_code)
      raise VoucherError, 'Voucher is invalid' if voucher.nil?
      raise VoucherError, 'Voucher does not apply to this course' unless voucher.course_id == @course.id
      raise VoucherError, 'Voucher is no longer redeemable' unless voucher.redeemable?
      raise VoucherError, 'Voucher has already been redeemed by this student' if VoucherRedemption.exists?(voucher: voucher, user: @user)

      redemption = VoucherRedemption.create!(
        voucher: voucher,
        user: @user,
        enrollment: @enrollment,
        redeemed_at: Time.current
      )

      @enrollment.update!(paid: true)
      CoursePurchase.find_or_create_by!(user: @user, course: @course) do |purchase|
        purchase.amount_cents = 0
        purchase.provider = 'voucher'
        purchase.provider_payment_id = "voucher_#{voucher.id}_#{@user.id}"
        purchase.purchased_at = redemption.redeemed_at
      end

      redemption
    end
  end
end