package com.velvet;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.core.io.ClassPathResource;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.mail.javamail.JavaMailSenderImpl;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.web.bind.annotation.*;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.*;
@SpringBootApplication
@EnableScheduling
@RestController
public class VelvetApplication {
 static final ObjectMapper JSON=new ObjectMapper();
 static final HttpClient HTTP=HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(15)).build();
 static final String DESTINATION="Velvetusa@outlook.com";
 public static void main(String[] args){SpringApplication.run(VelvetApplication.class,args);}
 static String env(String key){return System.getenv().getOrDefault(key,"").trim();}
 static String destination(){return env("ORDER_EMAIL").isEmpty()?DESTINATION:env("ORDER_EMAIL");}
 static String base(){return env("SUPABASE_URL").replaceAll("/+$","");}
 static boolean apiConfigured(){return !env("RESEND_API_KEY").isEmpty()&&!env("ORDER_FROM").isEmpty();}
 static boolean smtpConfigured(){return !env("SMTP_HOST").isEmpty()&&!env("SMTP_USER").isEmpty()&&!env("SMTP_PASSWORD").isEmpty();}
 @GetMapping(value="/config.js",produces="application/javascript")
 public ResponseEntity<String> config() throws Exception {
  String url=env("SUPABASE_URL"),key=env("SUPABASE_PUBLIC_KEY");
  boolean mailReady=!env("SUPABASE_SERVICE_ROLE_KEY").isEmpty()&&(apiConfigured()||smtpConfigured());
  return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body("window.VELVET_CONFIG="+JSON.writeValueAsString(Map.of("url",url,"key",key,"mailConfigured",mailReady,"serverPdf",true))+";");
 }
 // PWA public static resources. No credentials are included.
 @GetMapping(value="/manifest.webmanifest",produces="application/manifest+json")
 public ResponseEntity<ClassPathResource> pwaManifest() {
  return ResponseEntity.ok().cacheControl(CacheControl.noCache()).body(new ClassPathResource("static/manifest.webmanifest"));
 }
 @GetMapping(value="/sw.js",produces="application/javascript")
 public ResponseEntity<ClassPathResource> pwaServiceWorker() {
  return ResponseEntity.ok().cacheControl(CacheControl.noStore()).header("Service-Worker-Allowed","/").body(new ClassPathResource("static/sw.js"));
 }
 @GetMapping("/healthz") public Map<String,String> health(){return Map.of("status","ok","version","16");}
 static JsonNode rpc(String fn,Object payload) throws Exception {
  String key=env("SUPABASE_SERVICE_ROLE_KEY");
  HttpRequest req=HttpRequest.newBuilder(URI.create(base()+"/rest/v1/rpc/"+fn)).timeout(Duration.ofSeconds(30)).header("apikey",key).header("Authorization","Bearer "+key).header("Content-Type","application/json").POST(HttpRequest.BodyPublishers.ofString(JSON.writeValueAsString(payload))).build();
  HttpResponse<String> res=HTTP.send(req,HttpResponse.BodyHandlers.ofString());
  if(res.statusCode()<200||res.statusCode()>=300)throw new IllegalStateException("RPC error "+res.statusCode());
  return res.body().isBlank()?JSON.getNodeFactory().nullNode():JSON.readTree(res.body());
 }
 static OrderPdf.Order orderData(JsonNode order){
  Map<String,String> customer=new LinkedHashMap<>();for(String f:new String[]{"name","company","email","phone","address","notes"})customer.put(f,order.path("customer").path(f).asText(""));
  List<OrderPdf.Item> items=new ArrayList<>();
  for(JsonNode i:order.path("items")){int qty=i.path("qty").asInt(i.path("quantity").asInt(0));if(qty>0)items.add(new OrderPdf.Item(i.path("sku").asText(),i.path("name").asText(i.path("sku").asText()),qty));}
  return new OrderPdf.Order(order.path("id").asText(),order.path("created_at").asText(),customer,items);
 }
 // Fetch as the calling user's authenticated identity, never through service role; Supabase RLS
 // decides whether a customer owns this order or is an administrator.
 @GetMapping("/api/orders/{id}/pdf")
 public ResponseEntity<byte[]> getOrderPdf(@PathVariable String id,@RequestHeader(value="Authorization",required=false) String authorization) {
  if(authorization==null||!authorization.matches("Bearer [A-Za-z0-9._~-]+")||authorization.length()>12000)return ResponseEntity.status(401).build();
  try { UUID.fromString(id); } catch(Exception ex){return ResponseEntity.badRequest().build();}
  if(env("SUPABASE_PUBLIC_KEY").isEmpty()||base().isEmpty())return ResponseEntity.status(503).build();
  try {
   HttpRequest req=HttpRequest.newBuilder(URI.create(base()+"/rest/v1/orders?id=eq."+id+"&select=id,customer,items,created_at")).timeout(Duration.ofSeconds(25))
    .header("apikey",env("SUPABASE_PUBLIC_KEY")).header("Authorization",authorization).GET().build();
   var response=HTTP.send(req,HttpResponse.BodyHandlers.ofString());
   if(response.statusCode()==401||response.statusCode()==403)return ResponseEntity.status(403).build();
   if(response.statusCode()!=200)return ResponseEntity.status(502).build();
   JsonNode rows=JSON.readTree(response.body());if(!rows.isArray()||rows.isEmpty())return ResponseEntity.notFound().build();
   byte[] pdf=new OrderPdf(orderData(rows.get(0))).render();
   return ResponseEntity.ok().cacheControl(CacheControl.noStore()).header("X-Content-Type-Options","nosniff").header("Content-Disposition","attachment; filename=\"Velvet-PO-"+id+".pdf\"").contentType(MediaType.APPLICATION_PDF).body(pdf);
  } catch(Exception e){return ResponseEntity.status(500).build();}
 }
 static void sendViaApi(String id,byte[] pdf)throws Exception {
  Map<String,Object> payload=new LinkedHashMap<>();
  payload.put("from",env("ORDER_FROM"));payload.put("to",List.of(destination()));
  payload.put("subject","Velvet USA Trading | Purchase order "+id);
  payload.put("text","A new customer purchase order request is attached as PDF. Reference: "+id+". Please confirm pricing and availability. No payment has been collected.");
  payload.put("attachments",List.of(Map.of("filename","Velvet-PO-"+id+".pdf","content",Base64.getEncoder().encodeToString(pdf))));
  HttpRequest req=HttpRequest.newBuilder(URI.create("https://api.resend.com/emails")).timeout(Duration.ofSeconds(60)).header("Authorization","Bearer "+env("RESEND_API_KEY")).header("Content-Type","application/json").header("Idempotency-Key","velvet-order/"+id).POST(HttpRequest.BodyPublishers.ofString(JSON.writeValueAsString(payload))).build();
  HttpResponse<String> res=HTTP.send(req,HttpResponse.BodyHandlers.ofString());if(res.statusCode()<200||res.statusCode()>=300||!JSON.readTree(res.body()).hasNonNull("id"))throw new IllegalStateException("Email API rejected submission");
 }
 static void sendViaSmtp(String id,byte[] pdf)throws Exception {
  JavaMailSenderImpl mail=new JavaMailSenderImpl();
  mail.setHost(env("SMTP_HOST"));mail.setPort(env("SMTP_PORT").isEmpty()?587:Integer.parseInt(env("SMTP_PORT")));mail.setUsername(env("SMTP_USER"));mail.setPassword(env("SMTP_PASSWORD"));
  Properties props=mail.getJavaMailProperties();props.put("mail.smtp.auth","true");props.put("mail.smtp.starttls.enable","true");props.put("mail.smtp.starttls.required","true");props.put("mail.smtp.connectiontimeout","15000");props.put("mail.smtp.timeout","15000");props.put("mail.smtp.writetimeout","15000");
  var msg=mail.createMimeMessage();var helper=new MimeMessageHelper(msg,true,"UTF-8");helper.setFrom(env("SMTP_FROM").isEmpty()?env("SMTP_USER"):env("SMTP_FROM"));helper.setTo(destination());helper.setSubject("Velvet USA Trading | Purchase order "+id);
  helper.setText("A new customer purchase order request is attached as PDF. Reference: "+id+". Please confirm pricing and availability. No payment has been collected.");
  helper.addAttachment("Velvet-PO-"+id+".pdf",new ByteArrayResource(pdf),"application/pdf");mail.send(msg);
 }
 // Queue remains persistent even if mail credentials were not yet configured or network fails.
 @Scheduled(fixedDelay=30000,initialDelay=20000)
 public void sendQueuedOrder(){
  if(base().isEmpty()||env("SUPABASE_SERVICE_ROLE_KEY").isEmpty()||(!apiConfigured()&&!smtpConfigured()))return;
  String orderId="";
  try{
   JsonNode order=rpc("velvet13_claim_mail",Map.of());if(order==null||order.isNull()||!order.hasNonNull("id"))return;
   orderId=order.path("id").asText();byte[] pdf=new OrderPdf(orderData(order)).render();
   if(apiConfigured())sendViaApi(orderId,pdf);else sendViaSmtp(orderId,pdf);
   // success means provider accepted, not proof of inbox delivery.
   rpc("velvet13_finish_mail",Map.of("p_id",orderId,"p_success",true));
  }catch(Exception ex){
   System.err.println("Velvet email delivery failed: "+ex.getClass().getSimpleName());
   if(!orderId.isEmpty())try{rpc("velvet13_finish_mail",Map.of("p_id",orderId,"p_success",false));}catch(Exception ignored){}
  }
 }
}
