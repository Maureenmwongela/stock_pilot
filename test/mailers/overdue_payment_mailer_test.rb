
require "test_helper"

class OverduePaymentMailerTest < ActionMailer::TestCase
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
  end

  test "daily summary sends overdue details to the business owner" do
    purchase = purchases(:one)
    purchase.update!(due_date: 2.days.ago.to_date)

    mail = OverduePaymentMailer.daily_summary(
      @business,
      Sale.where(id: @sale.id),
      Purchase.where(id: purchase.id)
    )

    assert_equal [@business.user.email], mail.to
    assert_equal ["scribepas@gmail.com"], mail.from
    assert_equal "Daily overdue payment summary - #{@business.name}", mail.subject

    assert_match @business.user.name, mail.text_part.body.encoded
    assert_match @sale.receipt_number, mail.text_part.body.encoded
    assert_match purchase.purchase_number, mail.text_part.body.encoded

    assert_match @sale.receipt_number, mail.html_part.body.encoded
    assert_match purchase.purchase_number, mail.html_part.body.encoded
  end

  test "customer reminder sends sale details to the customer" do
    mail = OverduePaymentMailer.customer_reminder(@sale)

    assert_equal ["jane@example.com"], mail.to
    assert_equal ["scribepas@gmail.com"], mail.from
    assert_equal "Payment reminder - #{@business.name}", mail.subject

    assert_match "Jane Customer", mail.text_part.body.encoded
    assert_match @sale.receipt_number, mail.text_part.body.encoded
    assert_match @sale.balance_due.to_s, mail.text_part.body.encoded

    assert_match "Jane Customer", mail.html_part.body.encoded
    assert_match @sale.receipt_number, mail.html_part.body.encoded
  end

  test "supplier reminder sends purchase details to the supplier" do
    purchase = purchases(:one)
    purchase.update!(due_date: 2.days.ago.to_date)

    mail = OverduePaymentMailer.supplier_reminder(purchase)

    assert_equal [@supplier.email], mail.to
    assert_equal ["scribepas@gmail.com"], mail.from
    assert_equal "Overdue payment reminder - #{@business.name}", mail.subject

    assert_match @supplier.name, mail.text_part.body.encoded
    assert_match purchase.purchase_number, mail.text_part.body.encoded
    assert_match purchase.balance_due.to_s, mail.text_part.body.encoded

    assert_match @supplier.name, mail.html_part.body.encoded
    assert_match purchase.purchase_number, mail.html_part.body.encoded
  end
end
