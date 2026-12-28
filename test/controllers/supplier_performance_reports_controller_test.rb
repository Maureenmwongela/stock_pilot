
require "test_helper"

class SupplierPerformanceReportsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @business = businesses(:one)
    @supplier = suppliers(:one)

    sign_in(@user)
  end

  test "should get supplier performance reports" do
    get business_supplier_performance_reports_path(@business)

    assert_response :success
    assert_select "h1", /Supplier Performance Reports/
  end

  test "should display supplier summary metrics" do
    get business_supplier_performance_reports_path(@business)

    assert_response :success
    assert_select "body", /Total Suppliers/
    assert_select "body", /Committed Purchases/
    assert_select "body", /Outstanding Balances/
  end

  test "should calculate committed purchase performance" do
    purchase = purchases(:one)
    purchase.update!(status: "ordered")

    get business_supplier_performance_reports_path(@business)

    assert_response :success

    assert_select "body", /#{Regexp.escape(purchase.supplier.name)}/
    assert_select "body", /#{purchase.purchase_items.sum(:quantity)}/
  end

  test "should calculate supplier payments and outstanding balance" do
    purchase = purchases(:one)
    purchase.update!(status: "ordered")

    SupplierPayment.create!(
      purchase: purchase,
      user: @user,
      amount: 100.00,
      payment_method: "cash",
      paid_at: Time.current
    )

    get business_supplier_performance_reports_path(@business)

    assert_response :success
    assert_select "body", /Supplier Payments/
    assert_select "body", /Outstanding/
  end

  test "should calculate received quantities and fulfilment" do
    purchase = purchases(:one)
    purchase.update!(status: "ordered")

    receipt = purchase.purchase_receipts.create!(
      user: @user,
      receipt_number: "REC-PERFORMANCE-001",
      received_at: Time.current
    )

    receipt.purchase_receipt_items.create!(
      purchase_item: purchase.purchase_items.first,
      quantity_received: 1
    )

    get business_supplier_performance_reports_path(@business)

    assert_response :success
    assert_select "body", /Fulfilment/
    assert_select "body", /Received Qty/
  end

  test "should not access another user's supplier performance reports" do
    get business_supplier_performance_reports_path(businesses(:two))

    assert_response :not_found
  end

  test "should redirect unauthenticated users" do
    delete logout_path

    get business_supplier_performance_reports_path(@business)

    assert_redirected_to login_path
  end

  test "calculates exact supplier purchase delivery and payment figures" do
    purchase = purchases(:one)
    purchase.update!(status: "ordered")

    SupplierPayment.create!(
      purchase: purchase,
      user: @user,
      amount: 100.00,
      payment_method: "cash",
      paid_at: Time.current
    )

    receipt = purchase.purchase_receipts.create!(
      user: @user,
      receipt_number: "REC-EXACT-001",
      received_at: Time.current
    )

    receipt.purchase_receipt_items.create!(
      purchase_item: purchase.purchase_items.first,
      quantity_received: 1
    )

    get business_supplier_performance_reports_path(@business)

    assert_response :success

    assert_select "body", /KES 900\.00/
    assert_select "body", /KES 100\.00/
    assert_select "body", /KES 800\.00/
    assert_select "body", /100\.00%/
  end
end
