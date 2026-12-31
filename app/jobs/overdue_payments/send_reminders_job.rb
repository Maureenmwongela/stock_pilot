
module OverduePayments
  class SendRemindersJob < ApplicationJob
    queue_as :default

    def perform
      service = OverduePayments::SendReminders.new

      unless service.call
        message = "Overdue payment reminders completed with errors: #{service.errors.join('; ')}"

        Rails.logger.error(message)

        raise StandardError, message
      end
    end
  end
end
