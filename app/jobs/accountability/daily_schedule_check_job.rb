module Accountability
  class DailyScheduleCheckJob < ApplicationJob
    queue_as :default

    def perform
      Enrollment.active_only.find_each do |enrollment|
        Accountability::ScheduleChecker.new(user: enrollment.user, course: enrollment.course).call
      end
    end
  end
end