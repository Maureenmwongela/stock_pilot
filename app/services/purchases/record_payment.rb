module Purchases
    class RecordPayment
      attr_reader :payment, :errors

      def initialize(purchase:, user:, amount:, payment_method:,
                     paid_at: Time.current, reference: nil, notes: nil)
        @purchase = purchase
        @user = user
        @attributes = {
          amount: amount,
          payment_method: payment_method,
          paid_at: paid_at,
          reference: reference,
          notes: notes
        }
        @errors = []
      end

      def call
        @purchase.with_lock do
            if @purchase.cancelled?
                @errors << "Cancelled purchases cannot accept payments"
                raise ActiveRecord::Rollback
              end

          @payment = @purchase.supplier_payments.build(
            @attributes.merge(user: @user)
          )

          unless @payment.valid?
            @errors = @payment.errors.full_messages
            raise ActiveRecord::Rollback
          end

          @payment.save!
          @purchase.refresh_payment_status!
        end

        @payment&.persisted? && @errors.empty?
      rescue ActiveRecord::RecordInvalid => e
        @errors = e.record.errors.full_messages
        false
      end
    end
  end
