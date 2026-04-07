module Api
  module V1
    class PurchasesController < ApplicationController
      before_action :authenticate_user!
      before_action :set_course

      def create
        purchase = Billing::CoursePurchaser.new(user: current_user, course: @course, tenant_key: current_tenant_key).call(
          amount_cents: purchase_params.fetch(:amount_cents),
          currency: purchase_params.fetch(:currency, 'usd'),
          payment_method_token: purchase_params[:payment_method_token]
        )

        render json: { purchase: purchase_payload(purchase) }, status: :created
      rescue Billing::GatewayResolver::MissingGatewayError, Billing::ProviderClient::BillingError, ActiveRecord::RecordInvalid => error
        render json: { error: error.message }, status: :unprocessable_content
      end

      private

      def set_course
        @course = Course.find(params[:id] || params[:course_id])
      end

      def purchase_params
        params.permit(:amount_cents, :currency, :payment_method_token)
      end

      def purchase_payload(purchase)
        {
          id: purchase.id,
          amount_cents: purchase.amount_cents,
          provider: purchase.provider,
          provider_payment_id: purchase.provider_payment_id,
          purchased_at: purchase.purchased_at,
          course: {
            id: purchase.course.id,
            title: purchase.course.title
          }
        }
      end
    end
  end
end