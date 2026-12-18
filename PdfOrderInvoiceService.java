package com.velvet.service;

import com.lowagie.text.*;
import com.lowagie.text.pdf.*;
import org.springframework.stereotype.Service;

import java.awt.Color;
import java.io.ByteArrayOutputStream;
import java.util.List;
import java.util.Map;

@Service
public class PdfOrderInvoiceService {

    public byte[] generateOrderPdf(
            String orderCode,
            String customerName,
            String companyName,
            String email,
            String phone,
            String shippingAddress,
            String notes,
            List<Map<String, String>> items
    ) throws Exception {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        Document doc = new Document(PageSize.A4, 36, 36, 42, 36);
        PdfWriter.getInstance(doc, out);
        doc.open();

        Font titleFont = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 18, new Color(212, 175, 55));
        Font subFont = FontFactory.getFont(FontFactory.HELVETICA, 10, Color.DARK_GRAY);
        Font headFont = FontFactory.getFont(FontFactory.HELVETICA_BOLD, 10, Color.WHITE);
        Font bodyFont = FontFactory.getFont(FontFactory.HELVETICA, 9.5f, Color.BLACK);

        Paragraph header = new Paragraph("VELVET — ORDER / QUOTE SHEET", titleFont);
        header.setSpacingAfter(4);
        doc.add(header);
        doc.add(new Paragraph("Order Code: " + orderCode + "  |  Pricing: Upon Request", subFont));
        doc.add(new Paragraph(" "));

        // Customer details table
        PdfPTable customerTable = new PdfPTable(2);
        customerTable.setWidthPercentage(100);
        customerTable.setSpacingAfter(14);
        addMetaRow(customerTable, "Customer Name", customerName, headFont, bodyFont);
        addMetaRow(customerTable, "Company", companyName, headFont, bodyFont);
        addMetaRow(customerTable, "Email", email, headFont, bodyFont);
        addMetaRow(customerTable, "Phone", phone, headFont, bodyFont);
        addMetaRow(customerTable, "Address", shippingAddress, headFont, bodyFont);
        addMetaRow(customerTable, "Notes", notes == null || notes.isBlank() ? "-" : notes, headFont, bodyFont);
        doc.add(customerTable);

        // Full order items table
        PdfPTable table = new PdfPTable(new float[]{1.1f, 2.8f, 1.8f, 1.8f, 1.0f});
        table.setWidthPercentage(100);
        String[] headers = {"SKU", "Product", "Dimensions", "Packaging", "Qty"};
        for (String h : headers) {
            PdfPCell cell = new PdfPCell(new Phrase(h, headFont));
            cell.setBackgroundColor(new Color(15, 23, 42));
            cell.setPadding(6);
            table.addCell(cell);
        }

        for (Map<String, String> item : items) {
            table.addCell(new Phrase(item.getOrDefault("sku", ""), bodyFont));
            table.addCell(new Phrase(item.getOrDefault("name", ""), bodyFont));
            table.addCell(new Phrase(item.getOrDefault("dimensions", ""), bodyFont));
            table.addCell(new Phrase(item.getOrDefault("packaging", ""), bodyFont));
            table.addCell(new Phrase(item.getOrDefault("qty", "1"), bodyFont));
        }

        doc.add(table);
        doc.close();
        return out.toByteArray();
    }

    private void addMetaRow(PdfPTable table, String label, String val, Font labelFont, Font valFont) {
        PdfPCell c1 = new PdfPCell(new Phrase(label, labelFont));
        c1.setBackgroundColor(new Color(30, 41, 59));
        c1.setPadding(5);
        PdfPCell c2 = new PdfPCell(new Phrase(val == null ? "-" : val, valFont));
        c2.setPadding(5);
        table.addCell(c1);
        table.addCell(c2);
    }
}
