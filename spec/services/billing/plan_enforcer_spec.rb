RSpec.describe Billing::PlanEnforcer, type: :service do
  it 'grants access when the user has an active subscription' do
    user = create(:user, :student, plan: :free)
    create(:subscription, user: user, plan: :pro, status: :active, current_period_end: 2.weeks.from_now)

    result = described_class.new(user: user).call

    expect(result).to eq(accessible: true, reason: nil)
    expect(described_class.active_plan_for(user)).to eq('pro')
  end

  it 'grants access when the user purchased the course individually' do
    user = create(:user, :student, plan: :free)
    course = create(:course, :published)
    create(:course_purchase, user: user, course: course)

    result = described_class.new(user: user, course: course).call

    expect(result).to eq(accessible: true, reason: nil)
  end

  it 'denies access without paid entitlements' do
    user = create(:user, :student, plan: :free)

    result = described_class.new(user: user).call

    expect(result).to eq(accessible: false, reason: 'Upgrade your plan or purchase access to continue beyond preview lessons')
  end
end