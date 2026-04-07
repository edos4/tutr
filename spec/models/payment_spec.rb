RSpec.describe Payment, type: :model do
  subject(:payment) { build(:payment) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:subscription).optional }
  it { is_expected.to validate_numericality_of(:amount_cents).only_integer.is_greater_than_or_equal_to(0) }
  it { is_expected.to validate_presence_of(:currency) }
  it { is_expected.to validate_presence_of(:provider) }
  it { is_expected.to define_enum_for(:status).with_values(succeeded: 0, failed: 1, refunded: 2).backed_by_column_of_type(:integer) }
end