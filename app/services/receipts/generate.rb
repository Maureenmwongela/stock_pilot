
require "prawn"
require "prawn/table"
require "stringio"

module Receipts
  class Generate
    GREEN = "176B55"
    DARK = "172033"
    MUTED = "64748B"
    LIGHT = "F1F5F9"
    BORDER = "E2E8F0"

    def initialize(sale)
      @sale = sale
      @business = sale.business
    end

    def call
      pdf = Prawn::Document.new(
        page_size: "A4",
        margin: [40, 45, 45, 45]
      )

      pdf.font "Helvetica"
      pdf.default_leading 4

      draw_header(pdf)
      draw_sale_details(pdf)
      draw_items(pdf)
      draw_totals(pdf)
      draw_payments(pdf)
      draw_footer(pdf)

      @sale.receipt.attach(
        io: StringIO.new(pdf.render),
        filename: "receipt-#{@sale.receipt_number}.pdf",
        content_type: "application/pdf"
      )

      true
    end

    private

    def draw_header(pdf)
      pdf.fill_color GREEN
      pdf.fill_rectangle [0, pdf.cursor], pdf.bounds.width, 8

      pdf.move_down 20

      draw_business_logo(pdf)

      pdf.fill_color GREEN
      pdf.text @business.name.to_s.upcase,
               size: 23,
               style: :bold,
               align: :center

      pdf.move_down 6

      pdf.fill_color MUTED
      pdf.text "OFFICIAL SALES RECEIPT",
               size: 10,
               style: :bold,
               align: :center,
               character_spacing: 1

      draw_business_contacts(pdf)

      pdf.move_down 12
      pdf.stroke_color BORDER
      pdf.stroke_horizontal_rule
      pdf.move_down 16
    end

    def draw_business_logo(pdf)
      return unless @business.logo.attached?

      @business.logo.blob.open do |file|
        pdf.image(
          file.path,
          fit: [75, 75],
          position: :center
        )
      end

      pdf.move_down 10
    rescue StandardError => e
      Rails.logger.warn(
        "Business logo could not be added to receipt: #{e.message}"
      )
    end

    def draw_business_contacts(pdf)
      contacts = []

      contacts << "Phone: #{@business.phone}" if @business.phone.present?
      contacts << "Email: #{@business.email}" if @business.email.present?

      unless contacts.empty?
        pdf.move_down 8
        pdf.fill_color MUTED
        pdf.text contacts.join("  |  "),
                 size: 8,
                 align: :center
      end

      if @business.address.present?
        pdf.move_down 4
        pdf.fill_color MUTED
        pdf.text @business.address.to_s,
                 size: 8,
                 align: :center
      end
    end

    def draw_sale_details(pdf)
      pdf.fill_color DARK

      details = [
        [
          { content: "RECEIPT NUMBER", font_style: :bold, text_color: MUTED },
          { content: "DATE", font_style: :bold, text_color: MUTED },
          { content: "SERVED BY", font_style: :bold, text_color: MUTED }
        ],
        [
          @sale.receipt_number.to_s,
          @sale.sold_at.strftime("%d %b %Y, %I:%M %p"),
          @sale.user.name.to_s
        ]
      ]

      pdf.table(details, width: pdf.bounds.width) do
        cells.padding = [7, 9]
        cells.borders = []
        cells.size = 9
        columns(0..2).width = pdf.bounds.width / 3.0
        row(0).size = 8
        row(1).font_style = :bold
      end

      pdf.move_down 22
    end

    def draw_items(pdf)
      section_title(pdf, "ITEMS SOLD")

      rows = [
        ["PRODUCT", "QTY", "UNIT PRICE", "TOTAL"]
      ]

      @sale.sale_items.includes(:product).each do |item|
        rows << [
          item.product.name.to_s,
          item.quantity.to_s,
          money(item.unit_price),
          money(item.total_price)
        ]
      end

      pdf.table(rows, width: pdf.bounds.width) do
        cells.padding = [10, 8]
        cells.borders = [:bottom]
        cells.border_color = BORDER
        cells.size = 9
        cells.text_color = DARK
        cells.valign = :center

        row(0).background_color = GREEN
        row(0).text_color = "FFFFFF"
        row(0).font_style = :bold
        row(0).size = 8

        columns(0).width = pdf.bounds.width * 0.43
        columns(1).width = pdf.bounds.width * 0.12
        columns(2).width = pdf.bounds.width * 0.22
        columns(3).width = pdf.bounds.width * 0.23

        columns(1..3).align = :right
      end

      pdf.move_down 22
    end

    def draw_totals(pdf)
      section_title(pdf, "PAYMENT SUMMARY")

      summary = [
        ["Subtotal", money(@sale.subtotal)],
        ["Discount", money(@sale.discount_amount)],
        [
          {
            content: "TOTAL",
            font_style: :bold,
            text_color: GREEN,
            size: 12
          },
          {
            content: money(@sale.total_amount),
            font_style: :bold,
            text_color: GREEN,
            size: 12
          }
        ],
        ["Amount Paid", money(@sale.amount_paid)],
        [
          {
            content: "BALANCE DUE",
            font_style: :bold,
            text_color: DARK
          },
          {
            content: money(@sale.balance_due),
            font_style: :bold,
            text_color: DARK
          }
        ]
      ]

      pdf.table(
        summary,
        width: pdf.bounds.width * 0.58,
        position: :right
      ) do
        cells.padding = [8, 10]
        cells.borders = [:bottom]
        cells.border_color = BORDER
        cells.size = 9
        columns(0).width = pdf.bounds.width * 0.34
        columns(1).align = :right
        row(2).background_color = "EAF5F0"
        row(4).background_color = LIGHT
      end

      pdf.move_down 20

      status = @sale.status.to_s.humanize.upcase
      pdf.fill_color GREEN
      pdf.text "SALE STATUS: #{status}",
               size: 9,
               style: :bold,
               align: :right

      pdf.move_down 20
    end

    def draw_payments(pdf)
      section_title(pdf, "PAYMENT HISTORY")

      payments = @sale.sale_payments.order(:paid_at)

      if payments.any?
        rows = [["DATE", "METHOD", "REFERENCE", "AMOUNT"]]

        payments.each do |payment|
          rows << [
            payment.paid_at.strftime("%d %b %Y, %I:%M %p"),
            payment.payment_method.to_s.humanize,
            payment.reference.presence || "—",
            money(payment.amount)
          ]
        end

        pdf.table(rows, width: pdf.bounds.width) do
          cells.padding = [8, 6]
          cells.borders = [:bottom]
          cells.border_color = BORDER
          cells.size = 8
          cells.text_color = DARK

          row(0).background_color = LIGHT
          row(0).font_style = :bold
          row(0).size = 8

          columns(0).width = pdf.bounds.width * 0.28
          columns(1).width = pdf.bounds.width * 0.20
          columns(2).width = pdf.bounds.width * 0.27
          columns(3).width = pdf.bounds.width * 0.25
          columns(3).align = :right
        end
      else
        pdf.fill_color MUTED
        pdf.text "No payments recorded.", size: 9
      end
    end

    def draw_footer(pdf)
      pdf.move_down 35
      pdf.stroke_color BORDER
      pdf.stroke_horizontal_rule
      pdf.move_down 15

      pdf.fill_color GREEN
      pdf.text "THANK YOU FOR YOUR BUSINESS!",
               size: 11,
               style: :bold,
               align: :center

      pdf.move_down 5
      pdf.fill_color MUTED
      pdf.text "We appreciate your support.",
               size: 9,
               align: :center

      pdf.move_down 15
      pdf.text "Generated by StockPilot",
               size: 8,
               align: :center,
               color: MUTED
    end

    def section_title(pdf, title)
      pdf.fill_color GREEN
      pdf.text title, size: 11, style: :bold
      pdf.move_down 9
    end

    def money(amount)
      "#{@business.currency} #{format('%.2f', amount)}"
    end
  end
end
