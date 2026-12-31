
require "test_helper"
require "minitest/mock"

class BusinessSummaries::SendDailySummariesTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  setup do
    @business = businesses(:one)
  end

  test "sends a daily summary to each business owner" do
    service = BusinessSummaries::SendDailySummaries.new

    assert_emails Business.count do
      assert service.call
    end

    Business.find_each do |business|
      assert_not_nil business.reload.daily_summary_sent_at
    end
  end

  test "does not send duplicate summaries on the same day" do
    service = BusinessSummaries::SendDailySummaries.new

    service.call

    assert_no_emails do
      assert service.call
    end
  end

  test "does not send summaries for businesses with daily summaries disabled" do
    @business.update!(daily_summaries_enabled: false)

    service = BusinessSummaries::SendDailySummaries.new

    assert_emails Business.count - 1 do
      assert service.call
    end

    assert_nil @business.reload.daily_summary_sent_at
  end

  test "records email delivery failures without marking summaries as sent" do
    service = BusinessSummaries::SendDailySummaries.new

    DailyBusinessSummaryMailer.stub(
      :daily_summary,
      ->(*) { raise "Simulated email failure" }
    ) do
      assert_no_emails do
        assert_not service.call
      end
    end

    assert_nil @business.reload.daily_summary_sent_at
    assert_includes service.errors.join, "Simulated email failure"
  end

  test "includes correct daily business figures in the summary" do
    travel_to Time.zone.local(2026, 12, 30, 10, 0, 0) do
      service = BusinessSummaries::SendDailySummaries.new
      captured_summary = nil

      sale_service = Sales::Create.new(
        business: @business,
        user: users(:one),
        items: [
          {
            product_id: products(:one).id,
            quantity: 1
          }
        ],
        payment_amount: 5.00,
        payment_method: "cash"
      )

      assert sale_service.call, sale_service.errors.join("; ")

      purchase = purchases(:one)
      purchase.update_column(:created_at, Time.current)

      SupplierPayment.create!(
        purchase: purchase,
        user: users(:one),
        amount: 100.00,
        payment_method: "cash",
        paid_at: Time.current
      )

      Expense.create!(
        business: @business,
        user: users(:one),
        title: "Daily summary test expense",
        category: "rent",
        amount: 250.00,
        expense_date: Date.current
      )

      Expense.create!(
        business: @business,
        user: users(:one),
        title: "Archived test expense",
        category: "rent",
        amount: 500.00,
        expense_date: Date.current,
        archived_at: Time.current
      )

      DailyBusinessSummaryMailer.stub(
        :daily_summary,
        ->(business, summary) {
          captured_summary = summary if business == @business

          Object.new.tap do |mail|
            mail.define_singleton_method(:deliver_now) { true }
          end
        }
      ) do
        assert service.call, service.errors.join("; ")
      end

      assert_equal 1, captured_summary["Low-stock products"]
      assert_equal 1, captured_summary["Orders awaiting fulfilment"]
      assert_equal "KES 9.99", captured_summary["Sales today"]
      assert_equal 1, captured_summary["Number of sales today"]
      assert_equal "KES 5.00", captured_summary["Customer payments received today"]
      assert_equal "KES 4.99", captured_summary["Outstanding customer balances"]
      assert_equal "KES 900.00", captured_summary["Purchases today"]
      assert_equal 1, captured_summary["Number of purchases today"]
      assert_equal "KES 100.00", captured_summary["Supplier payments made today"]
      assert_equal "KES 800.00", captured_summary["Outstanding supplier balances"]
      assert_equal "KES 250.00", captured_summary["Expenses today"]
    end
  end
end
