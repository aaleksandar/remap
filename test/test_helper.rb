# Suppress known upstream warnings from gems
Warning[:deprecated] = false

ENV["RAILS_ENV"] ||= "test"

# Set encryption keys for tests
ENV["ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY"] ||= "test_primary_key_that_is_32_bytes"
ENV["ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY"] ||= "test_deterministic_key_32_bytes!"
ENV["ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT"] ||= "test_key_derivation_salt_value!!"

require_relative "../config/environment"
require "rails/test_help"

# Configure OmniAuth for testing
OmniAuth.config.test_mode = true
OmniAuth.config.silence_get_warning = true

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end

module ActionDispatch
  class IntegrationTest
    # Helper to sign in a user for integration tests
    def sign_in(user)
      OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
        provider: "google_oauth2",
        uid: user.uid,
        info: {
          email: user.email,
          name: user.name,
          image: user.avatar_url
        },
        credentials: {
          token: "mock_token",
          refresh_token: "mock_refresh_token"
        }
      )
      get "/auth/google_oauth2/callback"
    end

    def sign_out
      delete signout_path
    end
  end
end
