require "test_helper"

class LowStockAlertMailerTest < ActionMailer::TestCase
  test "notification sends low stock details to the business owner" do
    business = businesses(:one)
    product = products(:one)

    alert = LowStockAlert.create!(
      product: product,
      business: business,
      alerted_at: Time.current
    )

    mail = LowStockAlertMailer.notification(
      business,
      LowStockAlert.where(id: alert.id)
    )

    assert_equal [business.user.email], mail.to
    assert_equal ["scribepas@gmail.com"], mail.from
    assert_equal "Low stock alert - #{business.name}", mail.subject

    assert_match business.user.name, mail.text_part.body.encoded
    assert_match product.name, mail.text_part.body.encoded
    assert_match product.sku, mail.text_part.body.encoded
    assert_match product.quantity.to_s, mail.text_part.body.encoded
    assert_match product.low_stock_threshold.to_s, mail.text_part.body.encoded

    assert_match product.name, mail.html_part.body.encoded
  end
end