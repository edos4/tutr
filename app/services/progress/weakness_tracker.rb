module Progress
  class WeaknessTracker
    def initialize(user:, question:)
      @user = user
      @question = question
    end

    def call
      weakness = StudentWeakness.find_or_initialize_by(user: @user, topic: @question.topic)
      weakness.error_count = weakness.error_count.to_i + 1
      weakness.last_triggered_at = Time.current
      weakness.save!
      weakness
    end
  end
end