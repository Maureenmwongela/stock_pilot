
require "test_helper"
require "minitest/mock"

class OverduePayments::SendRemindersTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  setup do
    @user = users(:one)
    @business = businesses(:one)
    @product = products(:one)
    @supplier = suppliers(:one)

    service = Sales::Create.new(
      business: @business,
      user: @user,
      items: [{ product_id: @product.id, quantity: 1 }],
      discount_amount: "0.00",
      payment_amount: "0.00",
      due_date: 2.days.ago.to_date,
      customer_name: "Jane Customer",
      customer_email: "jane@example.com",
      customer_phone: "0712345678"
    )

    raise service.errors.join(", ") unless service.call

    @sale = service.sale

    @purchase = purchases(:one)
    @purchase.update!(
      status: "ordered",
      due_date: 2.days.ago.to_date
    )
  end

  test "sends customer, supplier and owner reminder emails" do
    service = OverduePayments::SendReminders.new

    assert_emails 3 do
      assert service.call
    end

    assert_not_nil @sale.reload.customer_reminded_at
    assert_not_nil @purchase.reload.supplier_reminded_at
    assert_not_nil @business.reload.overdue_summary_sent_at
  end

  test "does not send duplicate reminders on the same day" do
    service = OverduePayments::SendReminders.new

    service.call

    assert_no_emails do
      assert service.call
    end
  end

  test "does not remind archived suppliers" do
    @supplier.archive!

    service = OverduePayments::SendReminders.new

    assert_emails 2 do
      assert service.call
    end

    assert_nil @purchase.reload.supplier_reminded_at
    assert_not_nil @sale.reload.customer_reminded_at
    assert_not_nil @business.reload.overdue_summary_sent_at
  end

  test "includes sales without customer emails in owner summary" do
    @sale.update!(customer_email: nil)

    service = OverduePayments::SendReminders.new

    assert_emails 2 do
      assert service.call
    end

    assert_nil @sale.reload.customer_reminded_at
    assert_not_nil @purchase.reload.supplier_reminded_at
    assert_not_nil @business.reload.overdue_summary_sent_at
  end

  test "does not send customer reminders when customer reminders are disabled" do
    @business.update!(customer_payment_reminders_enabled: false)

    service = OverduePayments::SendReminders.new

    assert_emails 2 do
      assert service.call
    end

    assert_nil @sale.reload.customer_reminded_at
    assert_not_nil @purchase.reload.supplier_reminded_at
    assert_not_nil @business.reload.overdue_summary_sent_at
  end

  test "does not send supplier reminders when supplier reminders are disabled" do
    @business.update!(supplier_payment_reminders_enabled: false)

    service = OverduePayments::SendReminders.new

    assert_emails 2 do
      assert service.call
    end

    assert_not_nil @sale.reload.customer_reminded_at
    assert_nil @purchase.reload.supplier_reminded_at
    assert_not_nil @business.reload.overdue_summary_sent_at
  end

  test "does not send owner summaries when overdue summaries are disabled" do
    @business.update!(overdue_summaries_enabled: false)

    service = OverduePayments::SendReminders.new

    assert_emails 2 do
      assert service.call
    end

    assert_not_nil @sale.reload.customer_reminded_at
    assert_not_nil @purchase.reload.supplier_reminded_at
    assert_nil @business.reload.overdue_summary_sent_at
  end

  test "continues other reminders when customer email delivery fails" do
    service = OverduePayments::SendReminders.new

    OverduePaymentMailer.stub(
      :customer_reminder,
      ->(*) { raise "Simulated customer email failure" }
    ) do
      assert_emails 2 do
        assert_not service.call
      end
    end

    assert_nil @sale.reload.customer_reminded_at
    assert_not_nil @purchase.reload.supplier_reminded_at
    assert_not_nil @business.reload.overdue_summary_sent_at

    assert_includes service.errors.join, "Simulated customer email failure"
  end
end
