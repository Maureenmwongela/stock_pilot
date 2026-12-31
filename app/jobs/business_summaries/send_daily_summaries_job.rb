
module BusinessSummaries
  class SendDailySummariesJob < ApplicationJob
    queue_as :default

    def perform
      service = BusinessSummaries::SendDailySummaries.new

      unless service.call
        message = "Daily business summaries completed with errors: #{service.errors.join('; ')}"

        Rails.logger.error(message)

        raise StandardError, message
      end
    end
  end
end
