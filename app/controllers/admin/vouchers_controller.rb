module Admin
  class VouchersController < BaseController
    helper_method :api_bearer_token

    def index
      @courses = Course.order(:title)
      @vouchers = ::Admin::VoucherManager.new(actor: current_user).list(course_id: params[:course_id])
      render :index
    end
  end
end