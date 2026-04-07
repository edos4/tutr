module QueryCounter
  def count_queries
    count = 0
    callback = lambda do |_name, _start, _finish, _message_id, payload|
      next if payload[:name] == 'SCHEMA'
      next if payload[:cached]

      count += 1
    end

    ActiveSupport::Notifications.subscribed(callback, 'sql.active_record') do
      yield
    end

    count
  end
end

RSpec.configure do |config|
  config.include QueryCounter
end