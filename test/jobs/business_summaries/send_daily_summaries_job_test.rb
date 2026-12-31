require "test_helper"
require "minitest/mock"

class BusinessSummaries::SendDailySummariesJobTest < ActiveJob::TestCase
  test "successfully sends daily business summaries" do
    service = Minitest::Mock.new
    service.expect(:call, true)

    BusinessSummaries::SendDailySummaries.stub(:new, -> { service }) do
      assert_nothing_raised do
        BusinessSummaries::SendDailySummariesJob.perform_now
      end
    end

    service.verify
  end

  test "raises an error when the summary service fails" do
    service = Struct.new(:errors) do
      def call
        false
      end
    end.new(["Simulated email failure"])

    BusinessSummaries::SendDailySummaries.stub(:new, -> { service }) do
      error = assert_raises(StandardError) do
        BusinessSummaries::SendDailySummariesJob.perform_now
      end

      assert_includes error.message, "Simulated email failure"
    end
  end
end