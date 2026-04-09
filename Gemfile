source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.0.4"
gem "importmap-rails"
gem "turbo-rails"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder"
gem "devise", "~> 4.9"
gem "devise-jwt", "~> 0.12.1"
gem "faraday", "~> 2.12"
gem "rack-cors", "~> 2.0"
gem "redis", "~> 5.3"
gem "solid_queue"
gem "stripe", "~> 13.0"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

group :development, :test do
  gem "bullet", "~> 8.0"
  gem "capybara", "~> 3.40"
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"
  gem "database_cleaner-active_record", "~> 2.2"
  gem "factory_bot_rails", "~> 6.4"
  gem "faker", "~> 3.5"
  gem "rspec-rails", "~> 8.0"
  gem "selenium-webdriver", "~> 4.32"
  gem "shoulda-matchers", "~> 6.5"
  gem "vcr", "~> 6.3"
  gem "webmock", "~> 3.25"
end

group :development do
  gem "rack-mini-profiler", "~> 4.0"
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
end

gem "tailwindcss-rails", "~> 4.4"
