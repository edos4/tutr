module Api
  module V1
    class EnrollmentsController < ApplicationController
      before_action :authenticate_user!
      before_action :set_enrollment, only: :update

      def create
        course = Course.find(params[:id] || params[:course_id])
        enrollment = Enrollments::Enroller.new(user: current_user, course: course, params: enrollment_params).call

        render json: { enrollment: enrollment_payload(enrollment) }, status: :created
      rescue Enrollments::Enroller::EnrollmentError => error
        render json: { error: error.message }, status: :unprocessable_content
      end

      def index
        enrollments = current_user.enrollments.includes(:course).order(enrolled_at: :desc)
        render json: { enrollments: enrollments.map { |enrollment| enrollment_payload(enrollment) } }
      end

      def update
        @enrollment.update!(update_params)
        Dashboard::CacheInvalidator.invalidate!(current_user)
        render json: { enrollment: enrollment_payload(@enrollment) }, status: :ok
      end

      private

      def set_enrollment
        @enrollment = current_user.enrollments.find(params[:id])
      end

      def enrollment_params
        params.permit(:goal, :voucher_code)
      end

      def update_params
        params.require(:enrollment).permit(:status)
      end

      def enrollment_payload(enrollment)
        {
          id: enrollment.id,
          goal: enrollment.goal,
          status: enrollment.status,
          paid: enrollment.paid,
          enrolled_at: enrollment.enrolled_at,
          voucher_code: enrollment.voucher_redemption&.voucher&.code,
          course: {
            id: enrollment.course.id,
            title: enrollment.course.title,
            outcome: enrollment.course.outcome
          }
        }
      end
    end
  end
end