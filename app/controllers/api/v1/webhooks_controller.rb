module Api
  module V1
    class WebhooksController < ApplicationController
      def create
        setting = Billing::GatewayResolver.new(tenant_key: current_tenant_key).call(provider: params[:provider])
        payload = Billing::WebhookVerifier.new(
          provider: params[:provider],
          setting: setting,
          raw_body: request.raw_post,
          headers: request.headers
        ).verify!

        Billing::WebhookProcessor.new(provider: params[:provider], payload: payload, tenant_key: current_tenant_key).call
        render json: { message: 'SUCCESS' }, status: :ok
      rescue Billing::WebhookVerifier::InvalidSignatureError, Billing::GatewayResolver::MissingGatewayError => error
        render json: { error: error.message }, status: :bad_request
      end
    end
  end
end