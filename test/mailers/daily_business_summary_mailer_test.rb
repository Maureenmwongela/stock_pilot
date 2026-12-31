require "test_helper"

class DailyBusinessSummaryMailerTest < ActionMailer::TestCase
  setup do
    @business = businesses(:one)

    @summary = {
      "Sales today" => "KES 15,000.00",
      "Customer payments received" => "KES 10,000.00",
      "Purchases today" => "KES 5,000.00",
      "Supplier payments made" => "KES 2,000.00",
      "Expenses today" => "KES 1,500.00",
      "Low-stock products" => 3,
      "Orders awaiting fulfilment" => 2,
      "Outstanding customer balances" => "KES 5,000.00",
      "Outstanding supplier balances" => "KES 3,000.00"
    }
  end

  test "daily summary sends business report to the owner" do
    mail = DailyBusinessSummaryMailer.daily_summary(@business, @summary)

    assert_equal [@business.user.email], mail.to
    assert_equal ["scribepas@gmail.com"], mail.from
    assert_equal(
      "Daily business summary - #{@business.name} - #{Date.current.strftime('%d %b %Y')}",
      mail.subject
    )

    assert_match @business.user.name, mail.text_part.body.encoded
    assert_match @business.name, mail.text_part.body.encoded
    assert_match "Sales today", mail.text_part.body.encoded

    assert_match @business.name, mail.html_part.body.encoded
    assert_match "Sales today", mail.html_part.body.encoded
  end
end