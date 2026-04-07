RSpec.describe Enrollments::VoucherRedeemer, type: :service do
  it 'marks the enrollment paid when the voucher is valid' do
    admin = create(:user, :admin)
    student = create(:user, :student)
    course = create(:course, :published)
    enrollment = create(:enrollment, user: student, course: course, paid: false)
    voucher = create(:voucher, course: course, created_by: admin, code: 'ACCESS-100')

    redemption = described_class.new(user: student, course: course, enrollment: enrollment, voucher_code: voucher.code).call

    expect(redemption).to be_persisted
    expect(enrollment.reload.paid).to be(true)
  end

  it 'rejects invalid vouchers' do
    student = create(:user, :student)
    course = create(:course, :published)
    enrollment = create(:enrollment, user: student, course: course, paid: false)

    expect do
      described_class.new(user: student, course: course, enrollment: enrollment, voucher_code: 'BAD').call
    end.to raise_error(Enrollments::VoucherRedeemer::VoucherError, 'Voucher is invalid')
  end
end