module Api
  module V1
    class AuthController < ApplicationController
      def register
        user = User.new(registration_params)
        user.role = :student
        user.plan = :free
        user.save!

        render json: auth_payload(user), status: :created
      end

      def login
        user = User.find_for_database_authentication(email: login_params[:email].to_s.downcase)

        unless user&.valid_password?(login_params[:password])
          return render json: { error: 'Invalid email or password' }, status: :unauthorized
        end

        render json: auth_payload(user), status: :ok
      end

      def logout
        authenticate_user!
        return if performed?

        current_user.update_column(:jti, SecureRandom.uuid)
        head :no_content
      end

      private

      def registration_params
        params.require(:user).permit(:email, :password, :password_confirmation, :theme_preference)
      end

      def login_params
        params.require(:user).permit(:email, :password)
      end

      def auth_payload(user)
        token, = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)

        {
          token: token,
          user: {
            id: user.id,
            email: user.email,
            role: user.role,
            plan: user.plan,
            theme_preference: user.theme_preference,
            ai_credits_used: user.ai_credits_used
          }
        }
      end
    end
  end
end