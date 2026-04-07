RSpec.describe Admin::UserProvisioner, type: :service do
  it 'allows a super admin to create an admin' do
    super_admin = create(:user, :super_admin)

    user = described_class.new(actor: super_admin).create!(params: {
      email: 'principal@example.com',
      password: 'Password123!',
      password_confirmation: 'Password123!',
      role: 'admin'
    })

    expect(user).to be_admin
    expect(user.managed_by).to eq(super_admin)
  end

  it 'allows an admin to create a teacher' do
    admin = create(:user, :admin)

    teacher = described_class.new(actor: admin).create!(params: {
      email: 'teacher@example.com',
      password: 'Password123!',
      password_confirmation: 'Password123!',
      role: 'teacher'
    })

    expect(teacher).to be_teacher
    expect(teacher.managed_by).to eq(admin)
  end
end