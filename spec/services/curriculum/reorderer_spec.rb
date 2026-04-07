RSpec.describe Curriculum::Reorderer, type: :service do
  describe '#call' do
    it 'reorders records transactionally' do
      course = create(:course)
      first_module = create(:course_module, course: course, position: 1)
      second_module = create(:course_module, course: course, position: 2)

      result = described_class.new(scope: course.course_modules, ordered_ids: [second_module.id, first_module.id]).call

      expect(result.map(&:id)).to eq([second_module.id, first_module.id])
      expect(first_module.reload.position).to eq(2)
      expect(second_module.reload.position).to eq(1)
    end

    it 'raises an error for invalid ids' do
      course = create(:course)
      course_module = create(:course_module, course: course, position: 1)

      expect do
        described_class.new(scope: course.course_modules, ordered_ids: [course_module.id, 999_999]).call
      end.to raise_error(Curriculum::Reorderer::InvalidOrderingError)
    end

    it 'raises an error for duplicate ids' do
      course = create(:course)
      course_module = create(:course_module, course: course, position: 1)

      expect do
        described_class.new(scope: course.course_modules, ordered_ids: [course_module.id, course_module.id]).call
      end.to raise_error(Curriculum::Reorderer::InvalidOrderingError)
    end

    it 'rolls back on failure' do
      course = create(:course)
      first_module = create(:course_module, course: course, position: 1)
      second_module = create(:course_module, course: course, position: 2)

      allow_any_instance_of(CourseModule).to receive(:update!).and_wrap_original do |method, *args|
        record = method.receiver
        raise ActiveRecord::RecordInvalid, record if record.id == second_module.id

        method.call(*args)
      end

      expect do
        described_class.new(scope: course.course_modules, ordered_ids: [second_module.id, first_module.id]).call
      end.to raise_error(ActiveRecord::RecordInvalid)

      expect(first_module.reload.position).to eq(1)
      expect(second_module.reload.position).to eq(2)
    end
  end
end