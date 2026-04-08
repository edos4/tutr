RSpec.describe Admin::GenerateCourseDraftJob, type: :job do
  describe '.lock_active?' do
    it 'reports whether a course draft generation lock exists' do
      allow(described_class).to receive(:advisory_lock).and_return(false)

      expect(described_class.lock_active?(123)).to be(true)

      allow(described_class).to receive(:advisory_lock).and_return(true)
      allow(described_class).to receive(:advisory_unlock)

      expect(described_class.lock_active?(123)).to be(false)
      expect(described_class).to have_received(:advisory_unlock).with(instance_of(ActiveRecord::ConnectionAdapters::PostgreSQLAdapter), 123)
    end
  end

  describe '.generation_active?' do
    it 'reports true while a matching job is still queued' do
      allow(described_class).to receive(:lock_active?).with(123).and_return(false)
      allow(described_class).to receive(:queued?).with(123).and_return(true)

      expect(described_class.generation_active?(123)).to be(true)
    end
  end

  describe '#perform' do
    let(:admin) { create(:user, :admin) }
    let(:course) { create(:course) }

    it 'is enqueued on the default queue' do
      expect do
        described_class.perform_later(course.id, admin.id)
      end.to have_enqueued_job(described_class).with(course.id, admin.id).on_queue('default')
    end

    it 'delegates to the admin course draft generator' do
      generator = instance_double(Admin::CourseDraftGenerator, call: true)

      expect(Admin::CourseDraftGenerator).to receive(:new).with(course: course, actor: admin, mark_failed_on_error: false).and_return(generator)

      perform_enqueued_jobs do
        described_class.perform_later(course.id, admin.id)
      end
    end

    it 'does not mark the course failed while a retryable error is being retried' do
      generator = instance_double(Admin::CourseDraftGenerator)
      allow(generator).to receive(:call).and_raise(StandardError, 'boom')
      allow(Admin::CourseDraftGenerator).to receive(:new).and_return(generator)

      described_class.perform_now(course.id, admin.id)

      expect(course.reload.generation_status).not_to eq('failed')
    end
  end
end