
module Inventory
    class RecordMovement
      attr_reader :movement, :errors

      def initialize(product:, user:, movement_type:, quantity_change:,
                     notes: nil, sale_item: nil)
        @product = product
        @user = user
        @movement_type = movement_type.to_s
        @quantity_change = quantity_change
        @notes = notes
        @sale_item = sale_item
        @movement = nil
        @errors = []
      end

      def call
        return false unless valid_input?

        Product.transaction do
          @product.lock!

          if @product.archived?
            @errors << "Archived products cannot receive stock movements."
            raise ActiveRecord::Rollback
          end

          if @movement_type == "opening_stock" && @product.quantity != 0
            @errors << "Opening stock can only be recorded when current stock is zero."
            raise ActiveRecord::Rollback
          end

          quantity_before = @product.quantity
          quantity_after = quantity_before + @quantity_change

          if quantity_after.negative?
            @errors << "Insufficient stock. Available quantity: #{quantity_before}."
            raise ActiveRecord::Rollback
          end

          @product.update!(quantity: quantity_after)

          @movement = @product.stock_movements.create!(
            user: @user,
            sale_item: @sale_item,
            movement_type: @movement_type,
            quantity_change: @quantity_change,
            quantity_before: quantity_before,
            quantity_after: quantity_after,
            notes: @notes
          )
        end

        @errors.empty? && @movement&.persisted?
      rescue ActiveRecord::RecordInvalid => e
        @errors << e.record.errors.full_messages.join(", ")
        false
      end

      private

      def valid_input?
        unless StockMovement::MOVEMENT_TYPES.include?(@movement_type)
          @errors << "Invalid stock movement type."
          return false
        end

        unless @quantity_change.is_a?(Integer) &&
               (!@quantity_change.zero? || @movement_type == "opening_stock")
          @errors << "Quantity change must be a non-zero whole number."
          return false
        end

        unless @user.present?
          @errors << "A user is required to record this stock movement."
          return false
        end

        unless @product.business.user_id == @user.id
          @errors << "User must own the business associated with this product."
          return false
        end

        true
      end
    end
  end
