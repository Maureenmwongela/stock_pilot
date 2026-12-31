class OverduePaymentMailer < ApplicationMailer
    def daily_summary(business, sales, purchases)
      @business = business
      @sales = sales
      @purchases = purchases
  
      mail(
        to: @business.user.email,
        subject: "Daily overdue payment summary - #{@business.name}"
      )
    end
  
    def customer_reminder(sale)
      @sale = sale
      @business = sale.business
  
      mail(
        to: sale.customer_email,
        subject: "Payment reminder - #{@business.name}"
      )
    end
  
    def supplier_reminder(purchase)
      @purchase = purchase
      @supplier = purchase.supplier
      @business = purchase.business
  
      mail(
        to: @supplier.email,
        subject: "Overdue payment reminder - #{@business.name}"
      )
    end
  end