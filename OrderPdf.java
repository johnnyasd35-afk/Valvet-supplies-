package com.velvet;
import java.awt.*;
import java.awt.font.*;
import java.awt.image.BufferedImage;
import java.text.AttributedString;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.List;
import javax.imageio.ImageIO;
/** Self-contained PDF document renderer. AWT TextLayout handles Unicode and bidirectional text.
 * No prices are invented. All invoices are purchase-order requests, not payment receipts. */
public final class OrderPdf {
 public record Item(String sku,String description,int qty){}
 public record Order(String reference,String date,Map<String,String> customer,List<Item> items){}
 private static final int W=612,H=792,M=36,S=2;
 private static final Color NAVY=new Color(11,32,55), BLUE=new Color(7,78,131), GOLD=new Color(228,186,88), INK=new Color(28,46,63), MUTED=new Color(86,105,120), LINE=new Color(218,226,233), PALE=new Color(241,246,250);
 private final Font regular=font("Invoice-Regular.ttf",Font.PLAIN),bold=font("Invoice-Bold.ttf",Font.BOLD);
 private final List<BufferedImage> pages=new ArrayList<>();
 private final Order order; private BufferedImage image;private Graphics2D g; private float y;private boolean rowMode=false;
 public OrderPdf(Order order){this.order=order;}
 static Font font(String filename,int style){try(InputStream in=resource(filename)){return Font.createFont(Font.TRUETYPE_FONT,in).deriveFont(style,12f);}catch(Exception e){return new Font("SansSerif",style,12);}}
 private static InputStream resource(String filename)throws IOException {InputStream i=OrderPdf.class.getResourceAsStream("/"+filename);if(i!=null)return i;return new FileInputStream("resources/"+filename);}
 static String clean(String s){return s==null?"":s.replaceAll("[\\p{Cntrl}&&[^\\n\\t]]","").replace("\t"," ").strip();}
 private void rect(float x,float y,float w,float h,Color c){g.setColor(c);g.fill(new java.awt.geom.Rectangle2D.Float(x,y,w,h));}
 private void line(float x1,float y1,float x2,float y2,Color c){g.setColor(c);g.draw(new java.awt.geom.Line2D.Float(x1,y1,x2,y2));}
 private void text(String s,float x,float top,Font f,float size,Color c){String v=clean(s);if(v.isBlank())return;TextLayout layout=new TextLayout(v.replace('\n',' '),f.deriveFont(size),g.getFontRenderContext());g.setColor(c);layout.draw(g,x,top+layout.getAscent());}
 private List<TextLayout> wrap(String s,Font f,float size,float width){List<TextLayout> out=new ArrayList<>();for(String part:clean(s).split("\n",-1)){if(part.isEmpty())part=" ";AttributedString a=new AttributedString(part);a.addAttribute(TextAttribute.FONT,f.deriveFont(size));LineBreakMeasurer m=new LineBreakMeasurer(a.getIterator(),g.getFontRenderContext());while(m.getPosition()<part.length()){TextLayout l=m.nextLayout(width);if(l==null)break;out.add(l);}}return out;}
 private float height(List<TextLayout> lines){float h=0;for(TextLayout l:lines)h+=l.getAscent()+l.getDescent()+l.getLeading()+2;return h;}
 private void drawLines(List<TextLayout> lines,float x,float top,Color color){g.setColor(color);for(TextLayout l:lines){l.draw(g,x,top+l.getAscent());top+=l.getAscent()+l.getDescent()+l.getLeading()+2;}}
 private void page() throws IOException {
  if(g!=null){g.dispose();pages.add(image);}
  image=new BufferedImage(W*S,H*S,BufferedImage.TYPE_INT_RGB);g=image.createGraphics();g.scale(S,S);g.setRenderingHint(RenderingHints.KEY_ANTIALIASING,RenderingHints.VALUE_ANTIALIAS_ON);g.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING,RenderingHints.VALUE_TEXT_ANTIALIAS_ON);
  rect(0,0,W,H,Color.WHITE);rect(0,0,W,104,NAVY);rect(0,104,W,4,GOLD);
  text("VELVET USA TRADING",M,23,bold,20,Color.WHITE);
  text("Wholesale foodservice supplies",M,52,regular,10,Color.WHITE);
  text("Velvetusa@outlook.com",M,69,regular,10,Color.WHITE);
  try(InputStream in=resource("velvet-logo.png")){BufferedImage logo=ImageIO.read(in);if(logo!=null)g.drawImage(logo, W-108,11,82,82,null);}catch(Exception ignored){}
  text("PURCHASE ORDER REQUEST",M,124,bold,21,NAVY);
  text("Reference: "+clean(order.reference()),M,153,regular,10,INK);
  text("Date: "+clean(order.date()),M,170,regular,10,INK);
  text("Page "+(pages.size()+1),W-95,172,regular,9,MUTED);
  line(M,192,W-M,192,LINE);text("Quote pending • No payment collected",M,752,regular,9,MUTED);
  text("VELVET USA TRADING",W-168,752,bold,9,MUTED);
  y=209;if(rowMode)tableHead();
 }
 private void room(float h)throws IOException {if(y+h>730)page();}
 private void section(String s)throws IOException {room(31);rect(M,y,W-2*M,24,PALE);text(s,M+9,y+4,bold,11,BLUE);y+=32;}
 private void field(String name,String value)throws IOException {String v=clean(value);if(v.isEmpty())v="—";List<TextLayout> lines=wrap(v,regular,10,W-2*M-126);float h=height(lines)+7;room(h);text(name,M,y,bold,10,INK);drawLines(lines,M+126,y,INK);y+=h;}
 private void tableHead(){rect(M,y,W-2*M,27,BLUE);text("ITEM / SKU",M+9,y+6,bold,10,Color.WHITE);text("PRODUCT DESCRIPTION",M+99,y+6,bold,10,Color.WHITE);text("CASES",W-M-55,y+6,bold,10,Color.WHITE);y+=27;}
 private void row(Item item,int number)throws IOException {List<TextLayout> ls=wrap(item.description(),regular,10,W-2*M-175);float h=Math.max(32,height(ls)+12);room(h);if(number%2==0)rect(M,y,W-2*M,h,PALE);text(item.sku(),M+9,y+6,bold,9,INK);drawLines(ls,M+99,y+6,INK);text(Integer.toString(item.qty()),W-M-49,y+6,bold,10,INK);line(M,y+h,W-M,y+h,LINE);y+=h;}
 public byte[] render()throws IOException{
  page();section("CUSTOMER AND DELIVERY DETAILS");
  String[][] attrs={{"Name","name"},{"Business / company","company"},{"Email","email"},{"Phone","phone"},{"Delivery address","address"},{"Notes","notes"}};
  for(String[] a:attrs)field(a[0],order.customer().get(a[1]));
  y+=9;room(58);rowMode=true;tableHead();long total=0;int i=0;
  for(Item item:order.items()){row(item,++i);total+=item.qty();}
  rowMode=false;y+=10;room(63);rect(M,y,W-2*M,33,NAVY);
  text("TOTAL ORDERED CASES / PACKS",M+10,y+9,bold,11,Color.WHITE);text(Long.toString(total),W-M-60,y+9,bold,12,Color.WHITE);y+=45;
  text("Pricing, freight and availability to be confirmed by Velvet USA Trading.",M,y,regular,9,MUTED);
  g.dispose();pages.add(image);return pdf(pages);
 }
 static void ascii(ByteArrayOutputStream out,String s)throws IOException{out.write(s.getBytes(StandardCharsets.ISO_8859_1));}
 private static byte[] jpeg(BufferedImage image)throws IOException{ByteArrayOutputStream out=new ByteArrayOutputStream();ImageIO.write(image,"JPEG",out);return out.toByteArray();}
 private static byte[] pdf(List<BufferedImage> pages)throws IOException{
  ByteArrayOutputStream out=new ByteArrayOutputStream();ascii(out,"%PDF-1.4\n%\u00e2\u00e3\u00cf\u00d3\n");
  int count=2+pages.size()*3;long[] offsets=new long[count+1];
  offsets[1]=out.size();ascii(out,"1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n");
  StringBuilder kids=new StringBuilder();for(int i=0;i<pages.size();i++)kids.append(3+i*3).append(" 0 R ");
  offsets[2]=out.size();ascii(out,"2 0 obj\n<< /Type /Pages /Count "+pages.size()+" /Kids [ "+kids+"] >>\nendobj\n");
  for(int i=0;i<pages.size();i++){int pg=3+i*3,img=pg+1,content=pg+2;byte[] data=jpeg(pages.get(i));
   offsets[pg]=out.size();ascii(out,pg+" 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 "+W+" "+H+"] /Resources << /XObject << /Im0 "+img+" 0 R >> >> /Contents "+content+" 0 R >>\nendobj\n");
   offsets[img]=out.size();ascii(out,img+" 0 obj\n<< /Type /XObject /Subtype /Image /Width "+(W*S)+" /Height "+(H*S)+" /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length "+data.length+" >>\nstream\n");out.write(data);ascii(out,"\nendstream\nendobj\n");
   byte[] stream=("q\n"+W+" 0 0 "+H+" 0 0 cm\n/Im0 Do\nQ\n").getBytes(StandardCharsets.US_ASCII);
   offsets[content]=out.size();ascii(out,content+" 0 obj\n<< /Length "+stream.length+" >>\nstream\n");out.write(stream);ascii(out,"endstream\nendobj\n");
  }
  long xref=out.size();ascii(out,"xref\n0 "+(count+1)+"\n0000000000 65535 f \n");for(int i=1;i<=count;i++)ascii(out,String.format(Locale.ROOT,"%010d 00000 n \n",offsets[i]));ascii(out,"trailer\n<< /Size "+(count+1)+" /Root 1 0 R >>\nstartxref\n"+xref+"\n%%EOF\n");return out.toByteArray();
 }
 public static void main(String[] args)throws Exception{
  Map<String,String> c=Map.of("name","Test Customer / عميل تجريبي","company","Sample Restaurant","email","test@example.invalid","phone","(000) 000-0000","address","100 Test Street, Test City — test data only","notes","Illustrative order request. No prices or payment. Datos de ejemplo.");
  List<Item> items=new ArrayList<>();int n=args.length>1?Integer.parseInt(args[1]):3;
  if(n==3){
   items.add(new Item("VT-0001","[1,000 Ct] PP Plastic Heavy Weight Forks Unwrapped | Black",2));
   items.add(new Item("VT-0024","[150ct] 8\" x 8\" Microwaveable Mineral-Filled PP Hinged Food Containers | 1-Compartment | Black",3));
   items.add(new Item("VT-0068","[1,000 ct] 16 oz PET Cold Cups | 98mm | Clear",4));
  }else for(int i=1;i<=n;i++)items.add(new Item(String.format("VT-%04d",i),i%2==0?"[150ct] 8 x 8 Microwaveable Hinged Food Containers | 3-Compartment | Black":"[1,000 ct] PP Plastic Heavy Weight Forks | White",i+1));
  Order order=new Order("SAMPLE-V14-NOT-A-REAL-ORDER","2026-12-19",c,items);
  java.nio.file.Files.write(java.nio.file.Path.of(args[0]),new OrderPdf(order).render());
 }
}
