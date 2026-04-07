RSpec.describe VoucherRedemption, type: :model do
  subject(:voucher_redemption) { build(:voucher_redemption) }

  it { is_expected.to belong_to(:voucher) }
  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:enrollment) }
  it { is_expected.to validate_uniqueness_of(:voucher_id).scoped_to(:user_id) }
end