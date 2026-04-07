module Certificates
  class StudentCatalog
    def initialize(user:)
      @user = user
    end

    def call
      {
        certificates: certificates_payload,
        courses: course_payloads
      }
    end

    private

    def certificates_payload
      @user.certificates.includes(:course).order(created_at: :desc).map do |certificate|
        {
          id: certificate.id,
          uid: certificate.certificate_uid,
          status: certificate.status,
          issued_at: certificate.issued_at,
          verification_url: certificate.verification_url,
          course_id: certificate.course_id,
          course_title: certificate.course.title,
          completion_percentage: Progress::CompletionCalculator.new(user: @user, course: certificate.course).call
        }
      end
    end

    def course_payloads
      @user.enrollments.includes(course: { course_modules: :lessons }).order(enrolled_at: :desc).map do |enrollment|
        course = enrollment.course
        certificate = @user.certificates.find { |record| record.course_id == course.id }
        {
          id: course.id,
          title: course.title,
          outcome: course.outcome,
          completion_percentage: Progress::CompletionCalculator.new(user: @user, course: course).call,
          certificate_status: certificate&.status,
          certificate_uid: certificate&.certificate_uid,
          can_request_certificate: certificate.nil? || certificate.failed?
        }
      end
    end
  end
end