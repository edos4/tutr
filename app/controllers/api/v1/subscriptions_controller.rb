module Api
  module V1
    class SubscriptionsController < ApplicationController
      before_action :authenticate_user!
      before_action :set_subscription, only: %i[update destroy]

      def create
        subscription = Billing::SubscriptionManager.new(user: current_user, tenant_key: current_tenant_key).create!(
          plan: subscription_params.fetch(:plan),
          payment_method_token: subscription_params[:payment_method_token]
        )

        render json: { subscription: subscription_payload(subscription) }, status: :created
      rescue Billing::GatewayResolver::MissingGatewayError, Billing::ProviderClient::BillingError, ActiveRecord::RecordInvalid => error
        render json: { error: error.message }, status: :unprocessable_content
      end

      def update
        subscription = Billing::SubscriptionManager.new(user: current_user, tenant_key: current_tenant_key).update!(
          subscription: @subscription,
          plan: subscription_params.fetch(:plan),
          payment_method_token: subscription_params[:payment_method_token]
        )

        render json: { subscription: subscription_payload(subscription) }, status: :ok
      rescue Billing::GatewayResolver::MissingGatewayError, Billing::ProviderClient::BillingError, ActiveRecord::RecordInvalid => error
        render json: { error: error.message }, status: :unprocessable_content
      end

      def destroy
        subscription = Billing::SubscriptionManager.new(user: current_user, tenant_key: current_tenant_key).cancel!(subscription: @subscription)
        render json: { subscription: subscription_payload(subscription) }, status: :ok
      rescue Billing::GatewayResolver::MissingGatewayError, Billing::ProviderClient::BillingError, ActiveRecord::RecordInvalid => error
        render json: { error: error.message }, status: :unprocessable_content
      end

      private

      def set_subscription
        @subscription = current_user.subscriptions.find(params[:id])
      end

      def subscription_params
        params.permit(:plan, :payment_method_token)
      end

      def subscription_payload(subscription)
        {
          id: subscription.id,
          plan: subscription.plan,
          status: subscription.status,
          provider: subscription.provider,
          provider_subscription_id: subscription.provider_subscription_id,
          current_period_start: subscription.current_period_start,
          current_period_end: subscription.current_period_end,
          canceled_at: subscription.canceled_at
        }
      end
    end
  end
end