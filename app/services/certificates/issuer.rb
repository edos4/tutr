module Certificates
  class Issuer
    class IssuanceError < StandardError; end

    def initialize(user:, course:, provider_client: Certificates::ProviderClient.new)
      @user = user
      @course = course
      @provider_client = provider_client
    end

    def prepare!
      validate_completion!

      certificate = Certificate.find_or_initialize_by(user: @user, course: @course)
      return certificate if certificate.persisted? && certificate.issued?

      certificate.provider = ENV.fetch('CERTIFICATE_PROVIDER_NAME', 'mock_certifier')
      certificate.status = :pending
      certificate.metadata = certificate.metadata.presence || {}
      certificate.save!
      certificate
    end

    def call
      certificate = prepare!
      return certificate if certificate.issued?

      response = @provider_client.issue_certificate(
        user: @user,
        course: @course,
        certificate_uid: certificate.certificate_uid,
        metadata: {
          completion_percentage: Progress::CompletionCalculator.new(user: @user, course: @course).call,
          course_id: @course.id,
          user_id: @user.id
        }
      )

      certificate.update!(
        issued_at: Time.current,
        status: :issued,
        provider: response.fetch(:provider),
        provider_certificate_id: response.fetch(:provider_certificate_id),
        verification_url: response.fetch(:verification_url),
        metadata: certificate.metadata.merge(response.fetch(:metadata))
      )
      certificate
    rescue Certificates::ProviderClient::ProviderError => error
      certificate&.update!(status: :failed, metadata: certificate.metadata.merge('error' => error.message))
      raise IssuanceError, error.message
    end

    private

    def validate_completion!
      completion = Progress::CompletionCalculator.new(user: @user, course: @course).call
      raise IssuanceError, 'Course must be 100% complete before issuing a certificate' unless completion == 100

      question_ids = @course.lessons.joins(:questions).pluck('questions.id')
      return if question_ids.empty?

      correct_count = @user.answers.where(question_id: question_ids, is_correct: true).distinct.count(:question_id)
      raise IssuanceError, 'All required questions must be answered correctly before issuing a certificate' unless correct_count == question_ids.size
    end
  end
end