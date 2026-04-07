require 'rails_helper'

RSpec.describe User, type: :model do
  subject(:user) { build(:user) }

  it { is_expected.to define_enum_for(:role).with_values(student: 0, teacher: 1, admin: 2, super_admin: 3).backed_by_column_of_type(:integer) }
  it { is_expected.to define_enum_for(:plan).with_values(free: 0, pro: 1, enterprise: 2).backed_by_column_of_type(:integer) }
  it { is_expected.to define_enum_for(:theme_preference).with_values(system: 0, light: 1, dark: 2).backed_by_column_of_type(:integer) }
  it { is_expected.to have_many(:courses).with_foreign_key(:created_by_id).dependent(:restrict_with_exception) }
  it { is_expected.to validate_numericality_of(:ai_credits_used).is_greater_than_or_equal_to(0) }

  it 'defaults the plan to free' do
    expect(described_class.new.plan).to eq('free')
  end

  it 'supports the super_admin role' do
    expect(build(:user, :super_admin)).to be_super_admin
  end

  it 'includes the expected Devise modules' do
    expect(described_class.devise_modules).to include(
      :database_authenticatable,
      :registerable,
      :recoverable,
      :rememberable,
      :validatable,
      :jwt_authenticatable
    )
  end
end
