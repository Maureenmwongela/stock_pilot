class SuppliersController < ApplicationController
    before_action :require_login
    before_action :set_business
    before_action :set_supplier, only: [
      :edit, :update, :archive, :restore
    ]

    def index
      @suppliers = @business.suppliers.order(:name)
    end

    def new
      @supplier = @business.suppliers.new
    end

    def create
      @supplier = @business.suppliers.new(supplier_params)

      if @supplier.save
        redirect_to business_suppliers_path(@business),
                    notice: "Supplier created successfully."
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit
    end

    def update
      if @supplier.update(supplier_params)
        redirect_to business_suppliers_path(@business),
                    notice: "Supplier updated successfully."
      else
        render :edit, status: :unprocessable_content
      end
    end

    def archive
      @supplier.archive!

      redirect_to business_suppliers_path(@business),
                  notice: "Supplier archived successfully."
    rescue ActiveRecord::RecordInvalid
      redirect_to business_suppliers_path(@business),
                  alert: @supplier.errors.full_messages.to_sentence
    end

    def restore
      @supplier.restore!

      redirect_to business_suppliers_path(@business),
                  notice: "Supplier restored successfully."
    rescue ActiveRecord::RecordInvalid
      redirect_to business_suppliers_path(@business),
                  alert: @supplier.errors.full_messages.to_sentence
    end

    private

    def set_business
      @business = current_user.businesses.find(params[:business_id])
    end

    def set_supplier
      @supplier = @business.suppliers.find(params[:id])
    end

    def supplier_params
      params.require(:supplier).permit(
        :name,
        :contact_person,
        :phone,
        :email,
        :address,
        :notes
      )
    end
  end
