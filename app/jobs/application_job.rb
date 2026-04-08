class ApplicationJob < ActiveJob::Base
  self.enqueue_after_transaction_commit = true

  around_perform :instrument_job_execution

  # Automatically retry jobs that encountered a deadlock
  # retry_on ActiveRecord::Deadlocked

  # Most jobs are safe to ignore if the underlying records are no longer available
  # discard_on ActiveJob::DeserializationError

  private

  def instrument_job_execution
    started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    outcome = 'success'
    yield
  rescue StandardError
    outcome = 'failure'
    raise
  ensure
    duration_ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at) * 1000).round(1)
    Rails.logger.info("#{self.class.name} outcome=#{outcome} duration_ms=#{duration_ms}")
  end
end
