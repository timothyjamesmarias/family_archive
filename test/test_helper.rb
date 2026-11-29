ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

# Tests never call Cloud Vision: drop a key exported from the shell or .env.
ENV.delete("GOOGLE_VISION_API_KEY")

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    def create_admin(email: "admin@example.com")
      User.create!(email: email, password: "password123", name: "Admin", admin: true)
    end
  end
end

module ActionDispatch
  class IntegrationTest
    include Devise::Test::IntegrationHelpers
  end
end
