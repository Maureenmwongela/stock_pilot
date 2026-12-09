ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    parallelize(workers: :number_of_processors, with: :threads)

    fixtures :all
  end
end

module AuthenticationTestHelper
  def sign_in(user = users(:one))
    post login_path, params: {
      email: user.email,
      password: "password123"
    }
  end
end

class ActionDispatch::IntegrationTest
  include AuthenticationTestHelper
end
