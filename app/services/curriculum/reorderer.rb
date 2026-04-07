module Curriculum
  class Reorderer
    class InvalidOrderingError < StandardError; end

    def initialize(scope:, ordered_ids:)
      @scope = scope
      @ordered_ids = Array(ordered_ids).map(&:to_i)
    end

    def call
      validate_ordering!

      ActiveRecord::Base.transaction do
        records_by_id = @scope.index_by(&:id)
        @scope.update_all("position = position + #{temporary_offset}")

        @ordered_ids.each.with_index(1) do |id, position|
          records_by_id.fetch(id).update!(position: position)
        end
      end

      @scope.reload.order(:position).to_a
    end

    private

    def validate_ordering!
      raise InvalidOrderingError, 'Ordered IDs cannot be blank' if @ordered_ids.empty?
      raise InvalidOrderingError, 'Ordered IDs cannot contain duplicates' if @ordered_ids.uniq.length != @ordered_ids.length

      scope_ids = @scope.pluck(:id)
      return if scope_ids.sort == @ordered_ids.sort

      raise InvalidOrderingError, 'Ordered IDs must match the full set of records'
    end

    def temporary_offset
      @temporary_offset ||= @scope.count + @scope.maximum(:position).to_i + 1
    end
  end
end