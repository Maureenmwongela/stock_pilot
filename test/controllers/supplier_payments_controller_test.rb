
require "test_helper"

class SupplierPaymentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @purchase = purchases(:one)

    sign_in(@user)
  end

  def payment_params(attributes = {})
    {
      supplier_payment: {
        amount: "100.00",
        payment_method: "mpesa",
        paid_at: Time.current.strftime("%Y-%m-%dT%H:%M"),
        reference: "MPESA12345",
        notes: "Supplier payment"
      }.merge(attributes)
    }
  end

  test "records a supplier payment successfully" do
    assert_difference("SupplierPayment.count", 1) do
      post business_purchase_supplier_payments_path(
        @business,
        @purchase
      ), params: payment_params
    end

    assert_redirected_to business_purchase_path(@business, @purchase)
    assert_equal "Supplier payment recorded successfully.", flash[:notice]

    assert_equal "partially_paid", @purchase.reload.payment_status
    assert_equal 100, @purchase.amount_paid
  end

  test "rejects a payment exceeding the outstanding balance" do
    assert_no_difference("SupplierPayment.count") do
      post business_purchase_supplier_payments_path(
        @business,
        @purchase
      ), params: payment_params(amount: "901.00")
    end

    assert_redirected_to business_purchase_path(@business, @purchase)
    assert_equal "unpaid", @purchase.reload.payment_status
    assert flash[:alert].present?
  end

  test "rejects payments for cancelled purchases" do
    @purchase.update_column(:status, "cancelled")

    assert_no_difference("SupplierPayment.count") do
      post business_purchase_supplier_payments_path(
        @business,
        @purchase
      ), params: payment_params
    end

    assert_redirected_to business_purchase_path(@business, @purchase)
    assert flash[:alert].present?
  end

  test "does not allow access to another business's purchase" do
    assert_no_difference("SupplierPayment.count") do
      post business_purchase_supplier_payments_path(
        @business,
        purchases(:two)
      ), params: payment_params
    end

    assert_response :not_found
  end

  test "redirects unauthenticated users" do
    delete logout_path

    assert_no_difference("SupplierPayment.count") do
      post business_purchase_supplier_payments_path(
        @business,
        @purchase
      ), params: payment_params
    end

    assert_redirected_to login_path
  end
  test "rejects unsupported payment methods" do
    assert_no_difference("SupplierPayment.count") do
      post business_purchase_supplier_payments_path(
        @business,
        @purchase
      ), params: payment_params(payment_method: "crypto")
    end

    assert_redirected_to business_purchase_path(@business, @purchase)
    assert flash[:alert].present?
    assert_equal "unpaid", @purchase.reload.payment_status
  end
end
