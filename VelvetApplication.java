package com.velvet;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSenderImpl;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.Map;
import java.util.Properties;
@SpringBootApplication
@EnableScheduling
@RestController
public class VelvetApplication {
 static final ObjectMapper JSON=new ObjectMapper();
 static final HttpClient HTTP=HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(15)).build();
 public static void main(String[] args){SpringApplication.run(VelvetApplication.class,args);}
 static String env(String key){return System.getenv().getOrDefault(key,"").trim();}
 @GetMapping(value="/config.js",produces="application/javascript")
 public ResponseEntity<String> config() throws Exception {
  String url=env("SUPABASE_URL"),key=env("SUPABASE_PUBLIC_KEY");
  return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body("window.VELVET_CONFIG="+JSON.writeValueAsString(Map.of("url",url,"key",key))+";");
 }
 @GetMapping("/healthz") public Map<String,String> health(){return Map.of("status","ok","version","13");}
 static JsonNode rpc(String fn,Object payload) throws Exception {
  String url=env("SUPABASE_URL"),key=env("SUPABASE_SERVICE_ROLE_KEY");
  HttpRequest req=HttpRequest.newBuilder(URI.create(url.replaceAll("/+$","")+"/rest/v1/rpc/"+fn)).timeout(Duration.ofSeconds(30)).header("apikey",key).header("Authorization","Bearer "+key).header("Content-Type","application/json").POST(HttpRequest.BodyPublishers.ofString(JSON.writeValueAsString(payload))).build();
  HttpResponse<String> res=HTTP.send(req,HttpResponse.BodyHandlers.ofString());
  if(res.statusCode()<200||res.statusCode()>=300)throw new IllegalStateException("RPC error "+res.statusCode());
  return res.body().isBlank()?JSON.getNodeFactory().nullNode():JSON.readTree(res.body());
 }
 // No SMTP traffic unless server-side credentials and destination are configured.
 @Scheduled(fixedDelay=30000,initialDelay=20000)
 public void sendQueuedOrder(){
  if(env("SUPABASE_URL").isEmpty()||env("SUPABASE_SERVICE_ROLE_KEY").isEmpty()||env("SMTP_HOST").isEmpty()||env("SMTP_USER").isEmpty()||env("SMTP_PASSWORD").isEmpty()||env("ORDER_EMAIL").isEmpty())return;
  String orderId="";
  try{
   JsonNode order=rpc("velvet13_claim_mail",Map.of());
   if(order==null||order.isNull()||!order.hasNonNull("id"))return;
   orderId=order.path("id").asText();
   JavaMailSenderImpl mail=new JavaMailSenderImpl();
   mail.setHost(env("SMTP_HOST"));mail.setPort(env("SMTP_PORT").isEmpty()?587:Integer.parseInt(env("SMTP_PORT")));mail.setUsername(env("SMTP_USER"));mail.setPassword(env("SMTP_PASSWORD"));
   Properties props=mail.getJavaMailProperties();props.put("mail.smtp.auth","true");props.put("mail.smtp.starttls.enable","true");props.put("mail.smtp.starttls.required","true");props.put("mail.smtp.connectiontimeout","15000");props.put("mail.smtp.timeout","15000");props.put("mail.smtp.writetimeout","15000");
   StringBuilder body=new StringBuilder("New Velvet USA Trading order request\nReference: "+orderId+"\n");
   JsonNode c=order.path("customer");for(String field:new String[]{"name","company","email","phone","address","notes"})body.append(field).append(": ").append(c.path(field).asText()).append("\n");
   body.append("\nItems:\n");for(JsonNode i:order.path("items"))body.append(i.path("sku").asText()).append(" | ").append(i.path("name").asText()).append(" | ").append(i.path("qty").asText()).append(" case(s)\n");
   SimpleMailMessage msg=new SimpleMailMessage();msg.setFrom(env("SMTP_FROM").isEmpty()?env("SMTP_USER"):env("SMTP_FROM"));msg.setTo(env("ORDER_EMAIL"));msg.setSubject("Velvet USA Trading order "+orderId);msg.setText(body.toString());mail.send(msg);
   rpc("velvet13_finish_mail",Map.of("p_id",orderId,"p_success",true));
  }catch(Exception ex){
   // Never log SMTP credentials, raw payloads, addresses or customer details.
   System.err.println("Velvet email delivery failed: "+ex.getClass().getSimpleName());
   if(!orderId.isEmpty())try{rpc("velvet13_finish_mail",Map.of("p_id",orderId,"p_success",false));}catch(Exception ignored){}
  }
 }
}
