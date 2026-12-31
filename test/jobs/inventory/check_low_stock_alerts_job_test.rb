require "test_helper"
require "minitest/mock"

class Inventory::CheckLowStockAlertsJobTest < ActiveJob::TestCase
  class SuccessfulService
    def call
      true
    end
  end

  class FailedService
    attr_reader :errors

    def initialize
      @errors = ["Simulated email failure"]
    end

    def call
      false
    end
  end

  test "runs the low stock alert service" do
    Inventory::CheckLowStockAlerts.stub(
      :new,
      -> { SuccessfulService.new }
    ) do
      assert_nothing_raised do
        Inventory::CheckLowStockAlertsJob.perform_now
      end
    end
  end

  test "raises an error when the service reports failure" do
    logged_messages = []

    Inventory::CheckLowStockAlerts.stub(
      :new,
      -> { FailedService.new }
    ) do
      Rails.logger.stub(
        :error,
        ->(message) { logged_messages << message }
      ) do
        error = assert_raises(StandardError) do
          Inventory::CheckLowStockAlertsJob.perform_now
        end

        assert_includes error.message, "Simulated email failure"
      end
    end

    assert_includes logged_messages.join, "Simulated email failure"
  end
end