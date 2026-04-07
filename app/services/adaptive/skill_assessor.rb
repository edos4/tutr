module Adaptive
  class SkillAssessor
    def initialize(user:, question:, correct:, answered_at: Time.current)
      @user = user
      @question = question
      @correct = correct
      @answered_at = answered_at
    end

    def call
      profile = @user.skill_profile || @user.create_skill_profile!(skill_data: {}, overall_level: :beginner)
      self.class.assess!(profile: profile, question: @question, correct: @correct, answered_at: @answered_at)
    end

    def self.assess!(profile:, question:, correct:, answered_at:, persist: true)
      topic = question.topic
      current_score = profile.score_for(topic)
      target_score = correct ? 100.0 : 0.0
      weight = weight_for(question)
      delta = (target_score - current_score) * weight

      if persist
        profile.update_skill(topic, delta, answered_at: answered_at)
      else
        apply_without_persist(profile: profile, topic: topic, delta: delta, answered_at: answered_at)
      end

      profile
    end

    def self.replay!(user:)
      profile = user.skill_profile || user.create_skill_profile!(skill_data: {}, overall_level: :beginner)
      profile.update!(skill_data: {}, overall_level: :beginner)

      user.answers.includes(question: { lesson: { course_module: :course } }).order(:answered_at, :id).each do |answer|
        assess!(
          profile: profile,
          question: answer.question,
          correct: answer.is_correct,
          answered_at: answer.answered_at,
          persist: false
        )
      end

      profile.save!
      profile
    end

    def self.weight_for(question)
      case question.lesson.course_module.course.difficulty
      when 'advanced' then 0.4
      when 'intermediate' then 0.32
      else 0.24
      end
    end

    def self.apply_without_persist(profile:, topic:, delta:, answered_at:)
      key = topic.to_s.downcase.gsub(/[^a-z0-9]+/, '_').gsub(/\A_|_\z/, '')
      entry = profile.skill_data.fetch(key, { 'score' => 50.0, 'questions_answered' => 0, 'last_updated' => nil })
      entry['score'] = [[entry.fetch('score').to_f + delta, 0.0].max, 100.0].min.round(2)
      entry['questions_answered'] = entry.fetch('questions_answered').to_i + 1
      entry['last_updated'] = answered_at.to_date.iso8601

      profile.skill_data = profile.skill_data.merge(key => entry)
      average_score = profile.skill_data.values.sum { |value| value.fetch('score').to_f } / profile.skill_data.size
      profile.overall_level = SkillProfile.level_from_score(average_score)
    end

    private_class_method :apply_without_persist
  end
end