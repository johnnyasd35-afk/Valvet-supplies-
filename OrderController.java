package com.velvet.controller;

import com.velvet.service.OrderEmailService;
import com.velvet.service.PdfOrderInvoiceService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.*;

@RestController
@RequestMapping("/api/orders")
public class OrderController {

    private final PdfOrderInvoiceService pdfService;
    private final OrderEmailService emailService;

    public OrderController(PdfOrderInvoiceService pdfService, OrderEmailService emailService) {
        this.pdfService = pdfService;
        this.emailService = emailService;
    }

    @PostMapping("/submit")
    public ResponseEntity<Map<String, Object>> submitOrder(@RequestBody Map<String, Object> payload) throws Exception {
        String orderCode = "VLV-ORD-" + System.currentTimeMillis();
        String customerName = String.valueOf(payload.getOrDefault("customerName", ""));
        String companyName = String.valueOf(payload.getOrDefault("companyName", ""));
        String email = String.valueOf(payload.getOrDefault("email", ""));
        String phone = String.valueOf(payload.getOrDefault("phone", ""));
        String address = String.valueOf(payload.getOrDefault("address", ""));
        String notes = String.valueOf(payload.getOrDefault("notes", ""));

        @SuppressWarnings("unchecked")
        List<Map<String, String>> items = (List<Map<String, String>>) payload.getOrDefault("items", List.of());

        byte[] pdf = pdfService.generateOrderPdf(orderCode, customerName, companyName, email, phone, address, notes, items);
        emailService.sendOrderPdf(orderCode, email, pdf);

        return ResponseEntity.ok(Map.of(
            "status", "SENT",
            "orderCode", orderCode,
            "sentTo", "Velvetusa@outlook.com"
        ));
    }
}
