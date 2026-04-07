module Adaptive
  class RecalculateSkillsJob < ApplicationJob
    queue_as :low

    def perform(user_id)
      user = User.find(user_id)
      Adaptive::SkillAssessor.replay!(user: user)
    end
  end
end