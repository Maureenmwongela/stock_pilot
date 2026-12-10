
require "test_helper"

class StockMovementTest < ActiveSupport::TestCase
  setup do
    @product = products(:one)
    @user = users(:one)
  end

  test "valid stock movement" do
    movement = StockMovement.new(
      product: @product,
      user: @user,
      movement_type: "received",
      quantity_change: 5,
      quantity_before: 1,
      quantity_after: 6
    )

    assert movement.valid?
  end

  test "rejects an invalid movement type" do
    movement = build_movement(movement_type: "transfer")

    assert_not movement.valid?
  end

  test "rejects inconsistent stock balances" do
    movement = build_movement(
      quantity_change: 5,
      quantity_before: 1,
      quantity_after: 10
    )

    assert_not movement.valid?
    assert movement.errors[:quantity_after].any?
  end

  test "rejects negative resulting stock" do
    movement = build_movement(
      movement_type: "sold",
      quantity_change: -5,
      quantity_before: 2,
      quantity_after: -3
    )

    assert_not movement.valid?
  end

  test "rejects zero quantity adjustment" do
    movement = build_movement(
      movement_type: "adjustment",
      quantity_change: 0,
      quantity_before: 1,
      quantity_after: 1
    )

    assert_not movement.valid?
  end

  test "requires positive quantity for received stock" do
    movement = build_movement(
      movement_type: "received",
      quantity_change: -2,
      quantity_before: 1,
      quantity_after: -1
    )

    assert_not movement.valid?
  end

  test "requires negative quantity for sold stock" do
    movement = build_movement(
      movement_type: "sold",
      quantity_change: 2,
      quantity_before: 1,
      quantity_after: 3
    )

    assert_not movement.valid?
  end

  test "allows historical opening stock without a user" do
    movement = build_movement(
      movement_type: "opening_stock",
      quantity_change: 10,
      quantity_before: 0,
      quantity_after: 10,
      user: nil
    )

    assert movement.valid?
  end

  private

  def build_movement(attributes = {})
    defaults = {
      product: @product,
      user: @user,
      movement_type: "received",
      quantity_change: 5,
      quantity_before: 1,
      quantity_after: 6
    }

    StockMovement.new(defaults.merge(attributes))
  end
end
