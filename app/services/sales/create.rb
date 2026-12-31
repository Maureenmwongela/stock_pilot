
module Sales
  class Create
    attr_reader :sale, :errors

    def initialize(
      business:,
      user:,
      items:,
      discount_amount: 0,
      payment_amount: nil,
      payment_method: nil,
      payment_reference: nil,
      due_date: nil,
      customer_name: nil,
      customer_email: nil,
      customer_phone: nil
    )
      @business = business
      @user = user
      @items = items
      @discount_amount = discount_amount
      @payment_amount = payment_amount
      @payment_method = payment_method
      @payment_reference = payment_reference
      @due_date = due_date
      @customer_name = customer_name
      @customer_email = customer_email
      @customer_phone = customer_phone
      @errors = []
      @sale = @business.sales.new
    end

    def call
      normalized_items = normalize_items
      return false unless normalized_items

      Product.transaction do
        product_ids = normalized_items.map { |item| item[:product_id] }

        products = @business.products
          .where(id: product_ids)
          .order(:id)
          .lock
          .index_by(&:id)

        if products.size != product_ids.size
          @errors << "One or more products do not belong to this business."
          raise ActiveRecord::Rollback
        end

        normalized_items.each do |item|
          product = products[item[:product_id]]

          if product.archived?
            @errors << "#{product.name} is archived and cannot be sold."
            raise ActiveRecord::Rollback
          end

          if product.quantity < item[:quantity]
            @errors << "Insufficient stock for #{product.name}. Available: #{product.quantity}."
            raise ActiveRecord::Rollback
          end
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
        payment = decimal_value(@payment_amount)

        if payment.nil? || payment.negative? || payment > total
          @errors << "Enter a valid initial payment not exceeding the sale total."
          raise ActiveRecord::Rollback
        end

        if payment.positive? &&
           !SalePayment::PAYMENT_METHODS.include?(@payment_method.to_s)
          @errors << "Select a valid payment method."
          raise ActiveRecord::Rollback
        end

        @sale.assign_attributes(
          user: @user,
          receipt_number: generate_receipt_number,
          subtotal: subtotal,
          discount_amount: discount,
          total_amount: total,
          sold_at: Time.current,
          status: "unpaid",
          due_date: @due_date,
          customer_name: @customer_name,
          customer_email: @customer_email,
          customer_phone: @customer_phone
        )

        @sale.save!

        normalized_items.each do |item|
          product = products[item[:product_id]]
          quantity = item[:quantity]
          unit_price = product.selling_price
          line_total = unit_price * quantity

          sale_item = @sale.sale_items.create!(
            product: product,
            quantity: quantity,
            unit_price: unit_price,
            total_price: line_total
          )

          service = Inventory::RecordMovement.new(
            product: product,
            user: @user,
            sale_item: sale_item,
            movement_type: "sold",
            quantity_change: -quantity,
            notes: "Stock deducted for receipt #{@sale.receipt_number}."
          )

          unless service.call
            @errors.concat(service.errors)
            raise ActiveRecord::Rollback
          end
        end

        if payment.positive?
          @sale.sale_payments.create!(
            user: @user,
            amount: payment,
            payment_method: @payment_method,
            reference: @payment_reference,
            paid_at: Time.current
          )
        end

        @sale.refresh_payment_status!
      end

      @errors.empty? && @sale.persisted?
    rescue ActiveRecord::RecordInvalid => e
      @errors << e.record.errors.full_messages.join(", ")
      false
    rescue ActiveRecord::RecordNotUnique
      @errors << "Unable to generate a unique receipt number. Please try again."
      false
    end

    private

    def normalize_items
      unless @items.is_a?(Array)
        @errors << "Add at least one product to the sale."
        return false
      end

      normalized = []

      @items.each do |item|
        product_id = item[:product_id] || item["product_id"]
        quantity = item[:quantity] || item["quantity"]

        next if product_id.blank? && quantity.blank?

        unless product_id.to_s.match?(/\A\d+\z/) &&
               quantity.to_s.match?(/\A[1-9]\d*\z/)
          @errors << "Each sale item must have a valid product and positive whole-number quantity."
          return false
        end

        normalized << {
          product_id: product_id.to_i,
          quantity: quantity.to_i
        }
      end

      if normalized.empty?
        @errors << "Add at least one product to the sale."
        return false
      end

      if normalized.map { |item| item[:product_id] }.uniq.size != normalized.size
        @errors << "A product can only appear once in a sale."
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

    def generate_receipt_number
      "SP-#{Time.current.strftime('%Y%m%d')}-#{SecureRandom.hex(5).upcase}"
    end
  end
end
