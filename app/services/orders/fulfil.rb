
module Orders
    class Fulfil
      attr_reader :order, :sale, :errors

      def initialize(order:, user:)
        @order = order
        @user = user
        @sale = nil
        @errors = []
      end

      def call
        Order.transaction do
          @order.lock!

          unless @order.ready?
            @errors << "Only orders marked as ready can be fulfilled."
            raise ActiveRecord::Rollback
          end

          if @order.sale_id.present?
            @errors << "This order has already been fulfilled."
            raise ActiveRecord::Rollback
          end
          unless @user && @order.business.user_id == @user.id

            @errors << "You are not authorized to fulfil this order."
            raise ActiveRecord::Rollback
          end

          order_items = @order.order_items.order(:product_id).to_a

          if order_items.empty?
            @errors << "This order has no products to fulfil."
            raise ActiveRecord::Rollback
          end

          product_ids = order_items.map(&:product_id)

          products = @order.business.products
            .where(id: product_ids)
            .order(:id)
            .lock
            .index_by(&:id)

          if products.size != product_ids.size
            @errors << "One or more ordered products are no longer available."
            raise ActiveRecord::Rollback
          end

          order_items.each do |item|
            product = products[item.product_id]

            if product.archived?
              @errors << "#{product.name} is archived and cannot be sold."
              raise ActiveRecord::Rollback
            end

            if product.quantity < item.quantity
              @errors << "Insufficient stock for #{product.name}. Available: #{product.quantity}, required: #{item.quantity}."
              raise ActiveRecord::Rollback
            end
          end

          @sale = @order.business.sales.new(
            user: @user,
            receipt_number: generate_receipt_number,
            subtotal: @order.subtotal,
            discount_amount: @order.discount_amount,
            total_amount: @order.total_amount,
            sold_at: Time.current,
            status: "unpaid"
          )

          @sale.save!

          order_items.each do |item|
            product = products[item.product_id]

            sale_item = @sale.sale_items.create!(
              product: product,
              quantity: item.quantity,
              unit_price: item.unit_price,
              total_price: item.total_price
            )
            movement_service = Inventory::RecordMovement.new(
              product: product,
              user: @user,
              sale_item: sale_item,
              movement_type: "sold",
              quantity_change: -item.quantity,
              notes: "Stock deducted for fulfilled order #{@order.order_number}."
            )

            unless movement_service.call
              @errors.concat(movement_service.errors)
              raise ActiveRecord::Rollback
            end
          end


          @order.update!(
            status: "completed",
            sale: @sale
          )
        end

        @errors.empty? && @sale&.persisted? && @order.completed?
      rescue ActiveRecord::RecordInvalid => e
        @errors << e.record.errors.full_messages.join(", ")
        false
      rescue ActiveRecord::RecordNotUnique
        @errors << "Unable to generate a unique receipt number. Please try again."
        false
      end

      private

      def generate_receipt_number
        "SP-#{Time.current.strftime('%Y%m%d')}-#{SecureRandom.hex(5).upcase}"
      end
    end
  end
