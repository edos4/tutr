module Api
  module V1
    class CertificatesController < ApplicationController
      before_action :authenticate_user!, only: :show

      def show
        course = Course.find(params[:id])
        unless current_user.enrolled_courses.exists?(course.id) || current_user.can_manage_course?(course)
          return render_forbidden('You are not authorized to access certificates for this course')
        end

        certificate = Certificates::Issuer.new(user: current_user, course: course).prepare!
        Certificates::IssueCertificateJob.perform_later(certificate.id) if certificate.pending?

        render json: { certificate: certificate_payload(certificate) }, status: :ok
      rescue Certificates::Issuer::IssuanceError => error
        render json: { error: error.message }, status: :unprocessable_content
      end

      def verify
        render json: Certificates::Verifier.new(certificate_uid: params[:uid]).call, status: :ok
      end

      private

      def certificate_payload(certificate)
        {
          id: certificate.id,
          uid: certificate.certificate_uid,
          status: certificate.status,
          provider: certificate.provider,
          provider_certificate_id: certificate.provider_certificate_id,
          verification_url: certificate.verification_url,
          issued_at: certificate.issued_at
        }
      end
    end
  end
end