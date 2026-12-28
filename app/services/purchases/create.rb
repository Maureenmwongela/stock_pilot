module Purchases
    class Create
      attr_reader :purchase, :errors

      def initialize(business:, user:, supplier_id:, items:,
                     discount_amount: 0, expected_at: nil, notes: nil)
        @business = business
        @user = user
        @supplier_id = supplier_id
        @items = items
        @discount_amount = discount_amount
        @expected_at = expected_at
        @notes = notes
        @errors = []
      end

      def call
        ActiveRecord::Base.transaction do
          supplier = @business.suppliers.active.find_by(id: @supplier_id)

          unless supplier
            @errors << "Please select a valid active supplier."
            raise ActiveRecord::Rollback
          end

          @purchase = @business.purchases.build(
            supplier: supplier,
            user: @user,
            purchase_number: generate_purchase_number,
            status: "draft",
            payment_status: "unpaid",
            expected_at: @expected_at,
            notes: @notes,
            subtotal: 0,
            discount_amount: 0,
            total_amount: 0
          )

          normalized_items = normalize_items

          if normalized_items.empty?
            @errors << "Add at least one product to the purchase."
            raise ActiveRecord::Rollback
          end

          subtotal = 0

          normalized_items.each do |attributes|
            product = @business.products.active.find_by(
              id: attributes[:product_id]
            )

            unless product
              @errors << "One or more products are invalid or archived."
              raise ActiveRecord::Rollback
            end

            quantity = Integer(attributes[:quantity].to_s, 10)
            unit_cost = BigDecimal(attributes[:unit_cost].to_s, exception: false)

            unless unit_cost&.finite? && unit_cost == unit_cost.round(2)
              @errors << "Enter a valid unit cost with no more than two decimal places."
              raise ActiveRecord::Rollback
            end

            if quantity <= 0 || unit_cost.negative?
              @errors << "Quantities must be positive and costs cannot be negative."
              raise ActiveRecord::Rollback
            end

            line_total = (quantity * unit_cost).round(2)
            subtotal += line_total

            @purchase.purchase_items.build(
              product: product,
              product_name: product.name,
              sku: product.sku,
              quantity: quantity,
              unit_cost: unit_cost,
              total_cost: line_total
            )
          rescue ArgumentError, TypeError
            @errors << "Enter valid quantities and unit costs."
            raise ActiveRecord::Rollback
          end

          discount = BigDecimal(@discount_amount.to_s, exception: false)

          unless discount&.finite?
            @errors << "Enter a valid discount amount."
            raise ActiveRecord::Rollback
          end

          unless discount == discount.round(2)
            @errors << "Enter a valid discount with no more than two decimal places."
            raise ActiveRecord::Rollback
          end
          if discount.negative? || discount > subtotal
            @errors << "Discount must be between zero and the subtotal."
            raise ActiveRecord::Rollback
          end

          @purchase.subtotal = subtotal.round(2)
          @purchase.discount_amount = discount.round(2)
          @purchase.total_amount = (@purchase.subtotal - discount).round(2)

          unless @purchase.save
            @errors.concat(@purchase.errors.full_messages)
            raise ActiveRecord::Rollback
          end

          unless @purchase.purchase_items.all?(&:valid?)
            @errors.concat(
              @purchase.purchase_items.flat_map do |item|
                item.errors.full_messages
              end
            )
            raise ActiveRecord::Rollback
          end

          @purchase.purchase_items.each(&:save!)
        end

        @purchase&.persisted? && @errors.empty?
      rescue ActiveRecord::RecordInvalid => e
        @errors = e.record.errors.full_messages
        false
      rescue ActiveRecord::RecordNotUnique
        @errors = ["A purchase number conflict occurred. Please try again."]
        false
      end

      private

      def normalize_items
        items = Array(@items)

        unless items.all? { |item| item.respond_to?(:to_h) && item.to_h.is_a?(Hash) }
          @errors << "Purchase items contain invalid data."
          return []
        end

        items.map { |item| item.to_h.symbolize_keys }
      end

      def generate_purchase_number
        "PO-#{Time.current.strftime('%Y%m%d')}-#{SecureRandom.hex(5).upcase}"
      end
    end
  end
