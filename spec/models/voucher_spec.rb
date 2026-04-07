RSpec.describe Voucher, type: :model do
  subject(:voucher) { build(:voucher, code: ' course-100 ') }

  it { is_expected.to belong_to(:course) }
  it { is_expected.to belong_to(:created_by).class_name('User') }
  it { is_expected.to have_many(:voucher_redemptions).dependent(:destroy) }

  it 'normalizes the voucher code' do
    voucher.save!

    expect(voucher.code).to eq('COURSE-100')
  end

  it 'becomes not redeemable when exhausted' do
    voucher.redemptions_count = 3
    voucher.max_redemptions = 3

    expect(voucher).not_to be_redeemable
  end
end