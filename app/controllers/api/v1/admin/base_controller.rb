module Api
  module V1
    module Admin
      class BaseController < ApplicationController
        before_action :authenticate_user!

        private

        def authorize_admin_level!
          return if current_user.admin_level?

          render_forbidden('You are not authorized to access admin analytics')
        end

        def authorize_super_admin!
          return if current_user.super_admin?

          render_forbidden('You are not authorized to manage AI model settings')
        end
      end
    end
  end
end