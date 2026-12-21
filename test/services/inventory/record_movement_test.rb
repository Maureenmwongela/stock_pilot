
require "test_helper"

class Inventory::RecordMovementTest < ActiveSupport::TestCase
  setup do
    @product = products(:one)
    @user = users(:one)
  end

  test "records received stock and updates product quantity" do
    service = build_service(
      movement_type: "received",
      quantity_change: 5
    )

    assert_difference("StockMovement.count", 1) do
      assert service.call, service.errors.join(", ")
    end

    assert_equal 6, @product.reload.quantity
    assert_equal 5, service.movement.quantity_change
    assert_equal 1, service.movement.quantity_before
    assert_equal 6, service.movement.quantity_after
    assert_equal @user, service.movement.user
  end

  test "records sold stock and updates product quantity" do
    service = build_service(
      movement_type: "sold",
      quantity_change: -1
    )

    assert service.call, service.errors.join(", ")

    assert_equal 0, @product.reload.quantity
    assert_equal(-1, service.movement.quantity_change)
  end

  test "rejects movement that would cause negative stock" do
    service = build_service(
      movement_type: "sold",
      quantity_change: -5
    )

    assert_no_difference("StockMovement.count") do
      assert_not service.call
    end

    assert_equal 1, @product.reload.quantity
    assert_match(/Insufficient stock/, service.errors.join)
  end

  test "rejects movements for archived products" do
    @product.update!(archived_at: Time.current)

    service = build_service(
      movement_type: "received",
      quantity_change: 5
    )

    assert_no_difference("StockMovement.count") do
      assert_not service.call
    end

    assert_equal 1, @product.reload.quantity
    assert_match(/archived/i, service.errors.join)
  end

  test "rejects invalid movement types" do
    service = build_service(
      movement_type: "transfer",
      quantity_change: 5
    )

    assert_not service.call
    assert_match(/Invalid stock movement type/, service.errors.join)
  end

  test "rejects zero quantity for ordinary movements" do
    service = build_service(
      movement_type: "received",
      quantity_change: 0
    )

    assert_not service.call
    assert_equal 1, @product.reload.quantity
  end

  test "records zero opening stock" do
    @product.update!(quantity: 0)

    service = build_service(
      movement_type: "opening_stock",
      quantity_change: 0
    )

    assert_difference("StockMovement.count", 1) do
      assert service.call, service.errors.join(", ")
    end

    assert_equal 0, @product.reload.quantity
    assert_equal "opening_stock", service.movement.movement_type
  end

  test "rejects opening stock when product already has stock" do
    service = build_service(
      movement_type: "opening_stock",
      quantity_change: 5
    )

    assert_no_difference("StockMovement.count") do
      assert_not service.call
    end

    assert_equal 1, @product.reload.quantity
    assert_match(/Opening stock/, service.errors.join)
  end

  test "rejects non-integer quantity changes" do
    service = build_service(
      movement_type: "received",
      quantity_change: 1.5
    )

    assert_not service.call
    assert_equal 1, @product.reload.quantity
  end

  test "rejects missing user" do
    service = build_service(
      movement_type: "received",
      quantity_change: 5,
      user: nil
    )

    assert_not service.call
    assert_equal 1, @product.reload.quantity
  end
  test "rejects movement when user does not own the product business" do
    other_product = products(:two)

    service = Inventory::RecordMovement.new(
      product: other_product,
      user: @user,
      movement_type: "received",
      quantity_change: 5
    )

    assert_no_difference("StockMovement.count") do
      assert_not service.call
    end

    assert_equal 1, other_product.reload.quantity
    assert_match(/own the business/i, service.errors.join)
  end
  private

  def build_service(attributes = {})
    defaults = {
      product: @product,
      user: @user,
      movement_type: "received",
      quantity_change: 5
    }

    Inventory::RecordMovement.new(**defaults.merge(attributes))
  end
end
