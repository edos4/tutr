module Api
  module V1
    module Admin
      class StudentsController < BaseController
        before_action :authorize_admin_level!

        def show
          student = User.find(params[:id])
          render json: ::Admin::StudentDetail.new(student: student).call
        end
      end
    end
  end
end