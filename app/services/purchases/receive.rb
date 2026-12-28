module Purchases
    class Receive
      class ReceiveAborted < StandardError; end
      attr_reader :receipt, :errors

      def initialize(purchase:, user:, items:, delivery_reference: nil,
                     notes: nil, received_at: Time.current)
        @purchase = purchase
        @user = user
        @items = items
        @delivery_reference = delivery_reference
        @notes = notes
        @received_at = received_at
        @receipt = nil
        @errors = []
      end

      def call
        return false unless valid_input?

        Purchase.transaction do
          @purchase.with_lock do
            unless %w[ordered partially_received].include?(@purchase.status)
              add_error("Only ordered or partially received purchases can receive goods.")
              raise ReceiveAborted
            end

            receipt_items = normalize_items
            raise ReceiveAborted if receipt_items.nil?

            @receipt = @purchase.purchase_receipts.create!(
              user: @user,
              receipt_number: generate_receipt_number,
              received_at: @received_at,
              delivery_reference: @delivery_reference,
              notes: @notes
            )

            receipt_items.each do |purchase_item, quantity|
              create_receipt_item_and_movement(purchase_item, quantity)
            end

            raise ReceiveAborted if @errors.any?

            update_purchase_status!
          end
        end

        @errors.empty? && @receipt&.persisted?
      rescue ReceiveAborted
        false
      rescue ActiveRecord::RecordInvalid => e
        add_error(e.record.errors.full_messages.join(", "))
        false
      rescue ActiveRecord::RecordNotFound => e
        add_error(e.message)
        false
      rescue ActiveRecord::RecordNotUnique
        add_error("A receipt number conflict occurred. Please try again.")
        false
      end

      private

      def valid_input?
        unless @purchase.present? && @purchase.persisted?
          add_error("A saved purchase is required.")
          return false
        end

        unless @user.present? && @purchase.business.user_id == @user.id
          add_error("User must own the purchase's business.")
          return false
        end

        unless @items.is_a?(Array) && @items.any?
          add_error("At least one purchase item must be received.")
          return false
        end

        unless @purchase.purchase_items.exists?
          add_error("The purchase has no items to receive.")
          return false
        end

        true
      end

      def normalize_items
        normalized = []
        seen_ids = []

        @items.each do |item|
          unless item.is_a?(Hash)
            add_error("Each receipt item must be a valid purchase item.")
            return nil
          end

          purchase_item_id = item[:purchase_item_id] || item["purchase_item_id"]
          quantity = item[:quantity_received] || item["quantity_received"]

          if seen_ids.include?(purchase_item_id.to_s)
            add_error("A purchase item cannot appear more than once in a receipt.")
            return nil
          end

          seen_ids << purchase_item_id.to_s

          unless quantity.to_s.match?(/\A[1-9]\d*\z/)
            add_error("Received quantities must be positive whole numbers.")
            return nil
          end

          purchase_item = @purchase.purchase_items.lock.find_by(id: purchase_item_id)

          unless purchase_item
            add_error("A purchase item does not belong to this purchase.")
            return nil
          end

          quantity = quantity.to_i
          already_received = purchase_item.purchase_receipt_items.sum(:quantity_received)

          if already_received + quantity > purchase_item.quantity
            remaining = purchase_item.quantity - already_received
            add_error(
              "#{purchase_item.product_name}: only #{remaining} item(s) remain to be received."
            )
            return nil
          end

          normalized << [purchase_item, quantity]
        end

        normalized
      end

      def create_receipt_item_and_movement(purchase_item, quantity)
        product = purchase_item.product

        receipt_item = @receipt.purchase_receipt_items.create!(
          purchase_item: purchase_item,
          quantity_received: quantity
        )

        movement = Inventory::RecordMovement.new(
          product: product,
          user: @user,
          movement_type: "received",
          quantity_change: quantity,
          notes: "Purchase #{@purchase.purchase_number}, receipt #{@receipt.receipt_number}"
        )

        unless movement.call
          @errors.concat(movement.errors)
          raise ReceiveAborted
        end

        receipt_item
      end

      def update_purchase_status!
        total_ordered = @purchase.purchase_items.sum(:quantity)

        total_received = PurchaseReceiptItem
                         .joins(:purchase_item)
                         .where(purchase_items: { purchase_id: @purchase.id })
                         .sum(:quantity_received)

        if total_received == total_ordered
          @purchase.update!(
            status: "received",
            received_at: @received_at
          )
        else
          @purchase.update!(status: "partially_received")
        end
      end

      def generate_receipt_number
        loop do
          number = "REC-#{Time.current.strftime('%Y%m%d')}-#{SecureRandom.hex(4).upcase}"
          break number unless PurchaseReceipt.exists?(receipt_number: number)
        end
      end

      def add_error(message)
        @errors << message
      end
    end
  end
