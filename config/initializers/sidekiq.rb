redis_url = ENV.fetch('REDIS_URL', 'redis://127.0.0.1:6379/0')

return unless defined?(Sidekiq)

Sidekiq.configure_server do |config|
  config.redis = { url: redis_url }

  config.client_middleware do |chain|
    chain.add SidekiqUniqueJobs::Middleware::Client if defined?(SidekiqUniqueJobs)
  end

  config.server_middleware do |chain|
    chain.add SidekiqUniqueJobs::Middleware::Server if defined?(SidekiqUniqueJobs)
  end

  SidekiqUniqueJobs::Server.configure(config) if defined?(SidekiqUniqueJobs::Server)
end

Sidekiq.configure_client do |config|
  config.redis = { url: redis_url }

  config.client_middleware do |chain|
    chain.add SidekiqUniqueJobs::Middleware::Client if defined?(SidekiqUniqueJobs)
  end
end