module Certificates
  class Verifier
    def initialize(certificate_uid:)
      @certificate_uid = certificate_uid
    end

    def call
      certificate = Certificate.issued.includes(:user, :course).find_by!(certificate_uid: @certificate_uid)

      {
        certificate: {
          uid: certificate.certificate_uid,
          issued_at: certificate.issued_at,
          verification_url: certificate.verification_url,
          provider: certificate.provider,
          provider_certificate_id: certificate.provider_certificate_id,
          student: {
            id: certificate.user.id,
            email: certificate.user.email
          },
          course: {
            id: certificate.course.id,
            title: certificate.course.title,
            outcome: certificate.course.outcome
          },
          completion_percentage: Progress::CompletionCalculator.new(user: certificate.user, course: certificate.course).call
        }
      }
    end
  end
end