module Website
  class AuthController < ActionController::Base
    include HtmlTokenAuthentication

    layout 'application'

    def register
      user = User.new(registration_params)
      user.role = :student
      user.plan = :free
      user.save!

      sign_in_for_website!(user)
      redirect_to destination_for(user), notice: 'Account created.'
    rescue ActiveRecord::RecordInvalid => error
      redirect_to root_path(anchor: 'auth'), alert: error.record.errors.full_messages.to_sentence
    end

    def login
      user = User.find_for_database_authentication(email: login_params[:email].to_s.downcase)
      unless user&.valid_password?(login_params[:password])
        return redirect_to root_path(anchor: 'auth'), alert: 'Invalid email or password'
      end

      sign_in_for_website!(user)
      redirect_to destination_for(user), notice: 'Signed in.'
    end

    def logout
      if current_user.present?
        current_user.update_column(:jti, SecureRandom.uuid)
      end

      cookies.delete(:auth_token)
      redirect_to root_path, notice: 'Signed out.'
    end

    private

    def registration_params
      params.require(:user).permit(:email, :password, :password_confirmation, :theme_preference)
    end

    def login_params
      params.require(:user).permit(:email, :password)
    end

    def sign_in_for_website!(user)
      token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
      cookies.encrypted[:auth_token] = {
        value: token,
        httponly: true,
        same_site: :lax,
        expires: 2.weeks.from_now
      }
    end

    def destination_for(user)
      return '/admin/dashboard' if user.admin_level?

      '/dashboard'
    end
  end
end