class ApplicationController < ActionController::API
  rescue_from ActionController::ParameterMissing, with: :render_parameter_missing
  rescue_from ActiveRecord::RecordInvalid, with: :render_record_invalid
  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

  protected

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = authenticated_user_from_token
  end

  def user_signed_in?
    current_user.present?
  end

  def authenticate_user!
    return if user_signed_in?

    render json: { error: "Unauthorized" }, status: :unauthorized
  end

  def render_forbidden(message = "Forbidden")
    render json: { error: message }, status: :forbidden
  end

  def render_unprocessable_entity(record)
    render json: { errors: record.errors.full_messages }, status: :unprocessable_entity
  end

  def current_tenant_key
    request.headers['X-Tenant-Key'].presence || params[:tenant_key].presence || 'default'
  end

  private

  def authenticated_user_from_token
    token = current_auth_token
    return nil if token.blank?

    payload = Warden::JWTAuth::TokenDecoder.new.call(token)
    user = User.find_by(id: payload["sub"])
    return nil if user.nil? || user.jti != payload["jti"]

    user
  rescue JWT::DecodeError, JWT::VerificationError, JWT::ExpiredSignature
    nil
  end

  def bearer_token
    authorization = request.authorization
    return nil if authorization.blank?

    scheme, token = authorization.split(" ", 2)
    return nil unless scheme&.casecmp("Bearer")&.zero?

    token
  end

  def current_auth_token
    bearer_token.presence || request.cookie_jar.encrypted[:auth_token]
  end

  def render_parameter_missing(exception)
    render json: { error: exception.message }, status: :bad_request
  end

  def render_record_invalid(exception)
    render_unprocessable_entity(exception.record)
  end

  def render_not_found(exception)
    render json: { error: exception.message }, status: :not_found
  end
end
