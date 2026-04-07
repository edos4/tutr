RSpec.describe Billing::WebhookProcessor, type: :service do
  it 'processes stripe invoice.paid idempotently' do
    user = create(:user, :student)
    subscription = create(:subscription, user: user, provider: 'stripe', provider_subscription_id: 'sub_123')
    payload = {
      'type' => 'invoice.paid',
      'data' => {
        'object' => {
          'id' => 'in_123',
          'subscription' => 'sub_123',
          'payment_intent' => 'pi_123',
          'amount_paid' => 4_900,
          'currency' => 'usd'
        }
      }
    }

    processor = described_class.new(provider: :stripe, payload: payload)
    processor.call
    processor.call

    expect(Payment.where(provider_payment_id: 'pi_123').count).to eq(1)
    expect(subscription.reload.status).to eq('active')
  end

  it 'processes paymongo payment events into course purchases' do
    user = create(:user, :student)
    course = create(:course, :published)
    payload = {
      'data' => {
        'attributes' => {
          'type' => 'payment.paid',
          'data' => {
            'id' => 'paymongo_pay_123',
            'attributes' => {
              'amount' => 8_000,
              'metadata' => {
                'user_id' => user.id,
                'course_id' => course.id
              }
            }
          }
        }
      }
    }

    described_class.new(provider: :paymongo, payload: payload).call

    expect(CoursePurchase.find_by(provider_payment_id: 'paymongo_pay_123')).to have_attributes(user: user, course: course)
  end
end