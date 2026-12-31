require "test_helper"
require "minitest/mock"

module OverduePayments
  class SendRemindersJobTest < ActiveJob::TestCase
    test "successfully sends overdue payment reminders" do
      service = Object.new
      service.define_singleton_method(:call) { true }

      OverduePayments::SendReminders.stub(:new, -> { service }) do
        assert_nothing_raised do
          OverduePayments::SendRemindersJob.perform_now
        end
      end
    end

    test "raises an error when reminder delivery fails" do
      service = Object.new
      service.define_singleton_method(:call) { false }
      service.define_singleton_method(:errors) do
        ["Simulated email failure"]
      end

      OverduePayments::SendReminders.stub(:new, -> { service }) do
        assert_raises(StandardError) do
          OverduePayments::SendRemindersJob.perform_now
        end
      end
    end
  end
end
