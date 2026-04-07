module Admin
  class CertificatesController < BaseController
    def index
      @catalog = ::Admin::CertificateCatalog.new(actor: current_user).call
      render :index
    end
  end
end