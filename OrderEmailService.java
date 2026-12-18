package com.velvet.service;

import jakarta.mail.internet.MimeMessage;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Service;

@Service
public class OrderEmailService {

    private final JavaMailSender mailSender;

    @Value("${RFQ_RECIPIENT_EMAIL:Velvetusa@outlook.com}")
    private String recipientEmail;

    public OrderEmailService(JavaMailSender mailSender) {
        this.mailSender = mailSender;
    }

    public void sendOrderPdf(String orderCode, String customerEmail, byte[] pdfBytes) throws Exception {
        MimeMessage message = mailSender.createMimeMessage();
        MimeMessageHelper helper = new MimeMessageHelper(message, true, "UTF-8");
        helper.setTo(recipientEmail);
        if (customerEmail != null && !customerEmail.isBlank()) {
            helper.setReplyTo(customerEmail);
        }
        helper.setSubject("New Velvet Order / Quote PDF - " + orderCode);
        helper.setText("Attached is the formatted PDF order sheet for " + orderCode + ".", false);
        helper.addAttachment("Order_" + orderCode + ".pdf", new ByteArrayResource(pdfBytes));
        mailSender.send(message);
    }
}
