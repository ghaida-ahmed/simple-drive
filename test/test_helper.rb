ENV["RAILS_ENV"] ||= "test"
ENV["API_TOKEN"] = "test-token" # fixed token for tests (overrides any .env value)

require_relative "../config/environment"
require "rails/test_help"
require "tmpdir"
Dir[File.join(__dir__, "support/**/*.rb")].each { |f| require f }
