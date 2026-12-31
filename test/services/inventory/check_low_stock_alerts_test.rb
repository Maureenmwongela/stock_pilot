require "test_helper"
require "minitest/mock"
class Inventory::CheckLowStockAlertsTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  setup do
    @product = products(:one)
    @business = businesses(:one)

    @product.update!(
      quantity: 1,
      low_stock_threshold: 5
    )

    products(:two).update!(quantity: 10)
  end

  test "creates an alert for a low stock product" do
    assert_difference("LowStockAlert.count", 1) do
      assert_emails 1 do
        assert Inventory::CheckLowStockAlerts.new.call
      end
    end

    alert = LowStockAlert.find_by!(product: @product)

    assert_nil alert.resolved_at
    assert_not_nil alert.alerted_at
  end

  test "sends one notification email for a business" do
    assert_emails 1 do
      Inventory::CheckLowStockAlerts.new.call
    end
  end

  test "does not create duplicate alerts or resend notifications" do
    Inventory::CheckLowStockAlerts.new.call

    assert_no_difference("LowStockAlert.count") do
      assert_no_emails do
        Inventory::CheckLowStockAlerts.new.call
      end
    end
  end

  test "resolves an alert when stock recovers" do
    Inventory::CheckLowStockAlerts.new.call

    @product.update!(quantity: 10)

    Inventory::CheckLowStockAlerts.new.call

    assert_not_nil LowStockAlert.find_by!(product: @product).resolved_at
  end

  test "resolves an alert when a product is archived" do
    Inventory::CheckLowStockAlerts.new.call

    @product.archive!

    Inventory::CheckLowStockAlerts.new.call

    assert_not_nil LowStockAlert.find_by!(product: @product).resolved_at
  end

  test "creates a new alert after a previous alert is resolved" do
    Inventory::CheckLowStockAlerts.new.call

    previous_alert = LowStockAlert.find_by!(product: @product)
    previous_alert.update!(resolved_at: Time.current)

    assert_difference("LowStockAlert.count", 1) do
      Inventory::CheckLowStockAlerts.new.call
    end
  end

  test "keeps notification pending when email delivery fails" do
    service = Inventory::CheckLowStockAlerts.new

    LowStockAlertMailer.stub(
      :notification,
      ->(*) { raise "Simulated email failure" }
    ) do
      assert_not service.call
    end

    alert = LowStockAlert.find_by!(product: @product)

    assert_nil alert.alerted_at
    assert_includes service.errors.join, "Simulated email failure"
  end
end