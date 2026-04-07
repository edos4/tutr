class SkillProfile < ApplicationRecord
  enum :overall_level, { beginner: 0, intermediate: 1, advanced: 2 }, default: :beginner, validate: true

  belongs_to :user, inverse_of: :skill_profile

  validates :user_id, uniqueness: true

  def level_for(topic)
    self.class.level_from_score(score_for(topic))
  end

  def score_for(topic)
    topic_entry(topic).fetch('score').to_f
  end

  def update_skill(topic, delta, answered_at: Time.current)
    key = normalized_topic(topic)
    entry = topic_entry(key)
    entry['score'] = clamp_score(entry.fetch('score').to_f + delta.to_f)
    entry['questions_answered'] = entry.fetch('questions_answered').to_i + 1
    entry['last_updated'] = answered_at.to_date.iso8601

    self.skill_data = skill_data.merge(key => entry)
    self.overall_level = self.class.level_from_score(average_score)
    save!
    entry
  end

  def self.level_from_score(score)
    numeric_score = score.to_f
    return 'advanced' if numeric_score >= 80
    return 'intermediate' if numeric_score >= 50

    'beginner'
  end

  private

  def topic_entry(topic)
    key = normalized_topic(topic)
    skill_data.fetch(key, { 'score' => 50.0, 'questions_answered' => 0, 'last_updated' => nil })
  end

  def normalized_topic(topic)
    topic.to_s.downcase.gsub(/[^a-z0-9]+/, '_').gsub(/\A_|_\z/, '')
  end

  def clamp_score(score)
    [[score, 0.0].max, 100.0].min.round(2)
  end

  def average_score
    return 0 if skill_data.blank?

    total = skill_data.values.sum { |entry| entry.fetch('score').to_f }
    total / skill_data.size
  end
end