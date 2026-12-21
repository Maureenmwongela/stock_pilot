
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    parallelize(workers: 1, with: :threads)

    fixtures :all
  end
end

module AuthenticationTestHelper

def sign_in(user = users(:one))
  token = TrustedDevice.generate_token

  TrustedDevice.trust!(
    user: user,
    token: token,
    name: "Test browser"
  )

  cookies[:trusted_device] = token

  post login_path, params: {
    email: user.email,
    password: "password123"
  }
end

end

class ActionDispatch::IntegrationTest
  include AuthenticationTestHelper
end
