RSpec.describe Admin::VoucherManager, type: :service do
  it 'creates a voucher for a course' do
    admin = create(:user, :admin)
    course = create(:course, :published)

    voucher = described_class.new(actor: admin).create!(params: {
      course_id: course.id,
      code: 'SCHOOL-100',
      max_redemptions: 25
    })

    expect(voucher.code).to eq('SCHOOL-100')
    expect(voucher.course).to eq(course)
  end
end