class DailyBusinessSummaryMailer < ApplicationMailer
    def daily_summary(business, summary)
      @business = business
      @summary = summary
      @report_date = Date.current
  
      mail(
        to: @business.user.email,
        subject: "Daily business summary - #{@business.name} - #{@report_date.strftime('%d %b %Y')}"
      )
    end
  end