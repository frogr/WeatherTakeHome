ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "webmock/minitest"
require "minitest/mock"

# Configure WebMock to prevent real HTTP requests in tests
WebMock.disable_net_connect!(allow_localhost: true)

# Configure Geocoder for testing - override production config
Geocoder.configure(lookup: :test, cache: nil)

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
    def setup
      # Clear cache before each test for isolation
      Rails.cache.clear
    end
  end
end
