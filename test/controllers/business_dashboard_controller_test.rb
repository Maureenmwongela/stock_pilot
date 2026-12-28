
require "test_helper"

class BusinessDashboardControllerTest < ActionDispatch::IntegrationTest
  test "should show actual inventory statistics" do
    sign_in(users(:one))
    get business_dashboard_path(businesses(:one))

    assert_response :success

    assert_select ".sp-stat-number", count: 17
    assert_select "p", text: "Active Products"
    assert_select "p", text: "Products Needing Restocking"
    assert_select "p", text: "Product Categories"
    assert_select "p", text: "Active Customer Orders"
    assert_select "p", text: "Recorded Sales"
    assert_select "p", text: "Total Sales Value"
    assert_select "p", text: "Payments Received"
    assert_select "p", text: "Outstanding Balances"
    assert_select "p", text: "Recorded Purchases"
    assert_select "p", text: "Total Purchases Value"
    assert_select "p", text: "Supplier Payments Made"
    assert_select "p", text: "Outstanding Supplier Balance"
    assert_select "p", text: "Pending Deliveries"
    assert_select "p", text: "Total Expenses"
    assert_select "p", text: "Expenses This Month"
    assert_select "p", text: "Expense Records"
    assert_select "p", text: "Rent"
  end

  test "should not access another user's dashboard" do
    sign_in(users(:one))
    get business_dashboard_path(businesses(:two))

    assert_response :not_found
  end

  test "should exclude archived products from inventory statistics" do
    business = businesses(:one)

    archived_product = business.products.create!(
      name: "Archived Test Product",
      sku: "ARCH-001",
      category: categories(:one),
      cost_price: 10,
      selling_price: 20,
      quantity: 0,
      low_stock_threshold: 5
    )

    archived_product.archive!

    sign_in(users(:one))
    get business_dashboard_path(business)

    assert_response :success
    assert_select ".sp-stat-number", count: 17
  end

  test "should calculate sales, payments and outstanding balances correctly" do

    user = users(:one)
    business = businesses(:one)

    sale = Sale.create!(
      business: business,
      user: user,
      receipt_number: "DASH-TEST-001",
      subtotal: 1000,
      discount_amount: 0,
      total_amount: 1000,
      sold_at: Time.current,
      status: "unpaid"
    )

    SalePayment.create!(
      sale: sale,
      user: user,
      amount: 400,
      payment_method: "cash",
      paid_at: Time.current
    )

    Sale.create!(
      business: business,
      user: user,
      receipt_number: "DASH-TEST-002",
      subtotal: 500,
      discount_amount: 0,
      total_amount: 500,
      sold_at: Time.current,
      status: "cancelled"
    )

    sign_in(user)
    get business_dashboard_path(business)

    assert_response :success

    assert_select ".sp-stat" do |cards|
      sales_card = cards.find { |card| card.text.include?("Recorded Sales") }
      total_card = cards.find { |card| card.text.include?("Total Sales Value") }
      payments_card = cards.find { |card| card.text.include?("Payments Received") }
      balance_card = cards.find { |card| card.text.include?("Outstanding Balances") }

      assert_includes sales_card.text, "1"
      assert_includes total_card.text, "KES 1,000.00"
      assert_includes payments_card.text, "KES 400.00"
      assert_includes balance_card.text, "KES 600.00"
    end
  end

  test "should display financial amounts using the business configured currency" do
    business = businesses(:one)
    business.update!(currency: "USD")

    sign_in(users(:one))
    get business_dashboard_path(business)

    assert_response :success
    assert_select ".sp-section-heading", text: /Financial Overview/
    assert_select ".sp-stat-number", text: "USD 0.00", count: 4
  end
  test "should count only orders awaiting fulfilment" do
    user = users(:one)
    business = businesses(:one)
    completed_sale = Sale.create!(
      business: business,
      user: user,
      receipt_number: "DASH-COMPLETED-SALE",
      subtotal: 100,
      discount_amount: 0,
      total_amount: 100,
      sold_at: Time.current,
      status: "unpaid"
    )
    %w[pending confirmed in_progress ready completed cancelled].each_with_index do |status, index|
      Order.create!(
        business: business,
        user: user,
        sale: status == "completed" ? completed_sale : nil,
        order_number: "DASH-ORDER-#{index + 1}",
        customer_name: "Test Customer",
        status: status,
        subtotal: 100,
        discount_amount: 0,
        total_amount: 100
      )
    end

    sign_in(user)
    get business_dashboard_path(business)

    assert_response :success

    active_orders_card = css_select(".sp-stat").find do |card|
      card.text.include?("Active Customer Orders")
    end

    assert_not_nil active_orders_card
    assert_includes active_orders_card.text, "5"
  end
  test "should calculate expense totals and category breakdown correctly" do
    user = users(:one)
    business = businesses(:one)

    business.expenses.create!(
      user: user,
      title: "Electricity bill",
      category: "utilities",
      amount: 3000,
      expense_date: Date.current
    )

    business.expenses.create!(
      user: user,
      title: "Transport costs",
      category: "transport",
      amount: 2000,
      expense_date: Date.current
    )

    sign_in(user)
    get business_dashboard_path(business)

    assert_response :success

    assert_select ".sp-stat" do |cards|
      total_card = cards.find { |card| card.text.include?("Total Expenses") }
      monthly_card = cards.find { |card| card.text.include?("Expenses This Month") }
      count_card = cards.find { |card| card.text.include?("Expense Records") }

      assert_includes total_card.text, "KES 20,000.00"
      assert_includes monthly_card.text, "KES 20,000.00"
      assert_includes count_card.text, "3"
    end

    assert_select ".sp-stat" do |cards|
      utilities_card = cards.find { |card| card.text.include?("Utilities") }
      transport_card = cards.find { |card| card.text.include?("Transport") }

      assert_includes utilities_card.text, "KES 3,000.00"
      assert_includes transport_card.text, "KES 2,000.00"
    end
  end
  test "should calculate purchasing totals, supplier payments and pending deliveries correctly" do
    user = users(:one)
    business = businesses(:one)
    supplier = suppliers(:one)

    ordered_purchase = Purchase.create!(
      business: business,
      supplier: supplier,
      user: user,
      purchase_number: "DASH-PUR-001",
      status: "ordered",
      payment_status: "partially_paid",
      subtotal: 1200,
      discount_amount: 0,
      total_amount: 1200
    )

    Purchase.create!(
      business: business,
      supplier: supplier,
      user: user,
      purchase_number: "DASH-PUR-002",
      status: "partially_received",
      payment_status: "unpaid",
      subtotal: 800,
      discount_amount: 0,
      total_amount: 800
    )

    Purchase.create!(
      business: business,
      supplier: supplier,
      user: user,
      purchase_number: "DASH-PUR-003",
      status: "cancelled",
      payment_status: "unpaid",
      subtotal: 500,
      discount_amount: 0,
      total_amount: 500
    )

    SupplierPayment.create!(
      purchase: ordered_purchase,
      user: user,
      amount: 300,
      payment_method: "cash",
      paid_at: Time.current
    )

    SupplierPayment.create!(
      purchase: purchases(:one),
      user: user,
      amount: 200,
      payment_method: "mpesa",
      paid_at: Time.current
    )

    sign_in(user)
    get business_dashboard_path(business)

    assert_response :success

    assert_select ".sp-stat" do |cards|
      purchases_card = cards.find { |card| card.text.include?("Recorded Purchases") }
      total_card = cards.find { |card| card.text.include?("Total Purchases Value") }
      payments_card = cards.find { |card| card.text.include?("Supplier Payments Made") }
      balance_card = cards.find { |card| card.text.include?("Outstanding Supplier Balance") }
      deliveries_card = cards.find { |card| card.text.include?("Pending Deliveries") }

      assert_includes purchases_card.text, "3"
      assert_includes total_card.text, "KES 2,900.00"
      assert_includes payments_card.text, "KES 500.00"
      assert_includes balance_card.text, "KES 2,400.00"
      assert_includes deliveries_card.text, "2"
    end
  end
end
