module Admin
  class UserProvisioner
    class NotAuthorizedError < StandardError; end

    def initialize(actor:)
      @actor = actor
    end

    def list(role: nil)
      scope = list_scope
      scope = scope.where(role: role) if role.present?

      scope.order(:id).map do |user|
        {
          id: user.id,
          email: user.email,
          role: user.role,
          plan: user.plan,
          managed_by_id: user.managed_by_id
        }
      end
    end

    def create!(params:)
      role = params.fetch(:role).to_s

      case role
      when 'admin'
        raise NotAuthorizedError, 'Only super admins can create admins' unless @actor&.super_admin?

        User.create!(user_attributes(params).merge(role: :admin, plan: :pro, managed_by: @actor))
      when 'teacher'
        raise NotAuthorizedError, 'Only admins can create teachers' unless @actor&.admin?

        User.create!(user_attributes(params).merge(role: :teacher, plan: :pro, managed_by: @actor))
      else
        raise NotAuthorizedError, 'Only admin and teacher roles can be provisioned here'
      end
    end

    private

    def list_scope
      return User.where(role: :admin) if @actor&.super_admin?
      return @actor.managed_users.where(role: :teacher) if @actor&.admin?

      raise NotAuthorizedError, 'You are not authorized to manage users'
    end

    def user_attributes(params)
      params.slice(:email, :password, :password_confirmation, :theme_preference)
    end
  end
end