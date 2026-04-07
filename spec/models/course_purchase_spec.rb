RSpec.describe CoursePurchase, type: :model do
  subject(:course_purchase) { build(:course_purchase) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:course) }
  it { is_expected.to validate_presence_of(:provider) }
  it { is_expected.to validate_uniqueness_of(:user_id).scoped_to(:course_id) }
end