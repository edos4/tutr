module Api
  module V1
    module Admin
      class VouchersController < BaseController
        before_action :authorize_admin_level!

        def index
          render json: { vouchers: ::Admin::VoucherManager.new(actor: current_user).list(course_id: params[:course_id]) }
        rescue ::Admin::VoucherManager::NotAuthorizedError => error
          render_forbidden(error.message)
        end

        def create
          voucher = ::Admin::VoucherManager.new(actor: current_user).create!(params: voucher_params.to_h.symbolize_keys)
          render json: {
            voucher: {
              id: voucher.id,
              code: voucher.code,
              active: voucher.active,
              course_id: voucher.course_id,
              max_redemptions: voucher.max_redemptions,
              expires_at: voucher.expires_at
            }
          }, status: :created
        rescue ::Admin::VoucherManager::NotAuthorizedError => error
          render_forbidden(error.message)
        end

        private

        def voucher_params
          params.require(:voucher).permit(:course_id, :code, :active, :max_redemptions, :expires_at, metadata: {})
        end
      end
    end
  end
end