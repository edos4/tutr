module Certificates
  class IssueCertificateJob < ApplicationJob
    queue_as :default

    retry_on Certificates::ProviderClient::ProviderError, wait: 5.seconds, attempts: 3

    def perform(certificate_id)
      certificate = Certificate.find(certificate_id)
      return if certificate.issued?

      Certificates::Issuer.new(user: certificate.user, course: certificate.course).call
    end
  end
end