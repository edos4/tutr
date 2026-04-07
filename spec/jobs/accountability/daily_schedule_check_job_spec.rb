RSpec.describe Accountability::DailyScheduleCheckJob, type: :job do
  it 'iterates active enrollments and calls ScheduleChecker for each' do
    active_enrollment = create(:enrollment, status: :active)
    create(:enrollment, status: :paused)
    checker = instance_double(Accountability::ScheduleChecker, call: true)

    expect(Accountability::ScheduleChecker).to receive(:new).with(user: active_enrollment.user, course: active_enrollment.course).and_return(checker)

    described_class.perform_now
  end
end