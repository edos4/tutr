RSpec.describe Subscription, type: :model do
  subject(:subscription) { build(:subscription) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to have_many(:payments).dependent(:nullify) }
  it { is_expected.to validate_presence_of(:provider) }
  it { is_expected.to define_enum_for(:plan).with_values(pro: 0, enterprise: 1).backed_by_column_of_type(:integer) }
  it { is_expected.to define_enum_for(:status).with_values(active: 0, past_due: 1, canceled: 2, trialing: 3).backed_by_column_of_type(:integer) }

  it 'returns only active subscriptions with a future period end' do
    active_subscription = create(:subscription, status: :active, current_period_end: 2.days.from_now)
    create(:subscription, status: :canceled, current_period_end: 2.days.from_now)
    create(:subscription, status: :active, current_period_end: 1.day.ago)

    expect(described_class.active).to contain_exactly(active_subscription)
    expect(active_subscription).to be_active
  end
end