class CertificatesController < DashboardController
  helper_method :api_bearer_token

  before_action :authenticate_user!

  def index
    @catalog = Certificates::StudentCatalog.new(user: current_user).call
    render :index
  end

  private

  def api_bearer_token
    bearer_token
  end
end