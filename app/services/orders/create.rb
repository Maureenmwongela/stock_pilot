
module Orders
  class Create
    attr_reader :order, :errors

    def initialize(business:, user:, customer_name:, customer_phone: nil,
                    customer_email: nil, items:, discount_amount: 0,
                    expected_at: nil, due_date: nil, notes: nil)
      @business = business
      @user = user
      @customer_name = customer_name
      @customer_phone = customer_phone
      @customer_email = customer_email
      @items = items
      @discount_amount = discount_amount
      @expected_at = expected_at
      @due_date = due_date
      @notes = notes
      @errors = []
      @order = @business.orders.new
    end

    def call
      unless @user && @business.user_id == @user.id
        @errors << "You are not authorized to create orders for this business."
        return false
      end

      normalized_items = normalize_items
      return false unless normalized_items

      Order.transaction do
        product_ids = normalized_items.map { |item| item[:product_id] }

        products = @business.products
          .active
          .where(id: product_ids)
          .order(:id)
          .lock
          .index_by(&:id)

        if products.size != product_ids.size
          @errors << "One or more selected products are unavailable."
          raise ActiveRecord::Rollback
        end

        subtotal = normalized_items.sum do |item|
          products[item[:product_id]].selling_price * item[:quantity]
        end

        discount = decimal_value(@discount_amount)

        unless discount && discount >= 0 && discount <= subtotal
          @errors << "Enter a valid discount that does not exceed the subtotal."
          raise ActiveRecord::Rollback
        end

        total = subtotal - discount

        @order.assign_attributes(
          user: @user,
          order_number: generate_order_number,
          customer_name: @customer_name,
          customer_phone: @customer_phone,
          customer_email: @customer_email,
          status: "pending",
          expected_at: @expected_at,
          due_date: @due_date,
          notes: @notes,
          subtotal: subtotal,
          discount_amount: discount,
          total_amount: total
        )

        @order.save!

        normalized_items.each do |item|
          product = products[item[:product_id]]
          unit_price = product.selling_price
          quantity = item[:quantity]

          @order.order_items.create!(
            product: product,
            product_name: product.name,
            quantity: quantity,
            unit_price: unit_price,
            total_price: unit_price * quantity
          )
        end
      end

      @errors.empty? && @order.persisted?
    rescue ActiveRecord::RecordInvalid => e
      @errors << e.record.errors.full_messages.join(", ")
      false
    rescue ActiveRecord::RecordNotUnique
      @errors << "Unable to generate a unique order number. Please try again."
      false
    end

    private

    def normalize_items
      unless @items.is_a?(Array)
        @errors << "Add at least one product to the order."
        return false
      end

      normalized = []

      @items.each do |item|
        unless item.respond_to?(:key?)
          @errors << "Each order item must contain a product and quantity."
          return false
        end

        product_id = item[:product_id] || item["product_id"]
        quantity = item[:quantity] || item["quantity"]

        next if product_id.blank? && quantity.blank?

        unless product_id.to_s.match?(/\A\d+\z/) &&
               quantity.to_s.match?(/\A[1-9]\d*\z/)
          @errors << "Each order item must have a valid product and positive whole-number quantity."
          return false
        end

        normalized << {
          product_id: product_id.to_i,
          quantity: quantity.to_i
        }
      end

      if normalized.empty?
        @errors << "Add at least one product to the order."
        return false
      end

      if normalized.map { |item| item[:product_id] }.uniq.size != normalized.size
        @errors << "A product can only appear once in an order."
        return false
      end

      normalized
    end

    def decimal_value(value)
      return BigDecimal("0") if value.blank?

      number = BigDecimal(value.to_s)
      number.finite? ? number : nil
    rescue ArgumentError, TypeError
      nil
    end

    def generate_order_number
      "ORD-#{Time.current.strftime('%Y%m%d')}-#{SecureRandom.hex(5).upcase}"
    end
  end
end
