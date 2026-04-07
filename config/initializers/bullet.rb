if defined?(Bullet)
  Rails.application.configure do
    config.after_initialize do
      Bullet.enable = Rails.env.development? || Rails.env.test?
      Bullet.raise = false
      Bullet.bullet_logger = true
      Bullet.console = false
      Bullet.rails_logger = true
      Bullet.add_footer = false
    end
  end
end