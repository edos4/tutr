module TestSupport
  class SessionsController < ActionController::Base
    def create
      user = User.find(params[:id])
      token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)

      cookies.encrypted[:auth_token] = {
        value: token,
        httponly: true,
        same_site: :lax,
        expires: 2.weeks.from_now
      }

      redirect_to '/admin/dashboard'
    end
  end
end