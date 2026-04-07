module Admin
  class CertificateCatalog
    def initialize(actor:)
      @actor = actor
    end

    def call
      certificates = Certificate.includes(:user, :course).order(created_at: :desc)

      {
        summary: {
          total: certificates.count,
          issued: certificates.issued.count,
          pending: certificates.pending.count,
          failed: certificates.failed.count
        },
        certificates: certificates.limit(30).map do |certificate|
          {
            id: certificate.id,
            uid: certificate.certificate_uid,
            status: certificate.status,
            issued_at: certificate.issued_at,
            verification_url: certificate.verification_url,
            provider: certificate.provider,
            course_title: certificate.course.title,
            student_email: certificate.user.email
          }
        end
      }
    end
  end
end