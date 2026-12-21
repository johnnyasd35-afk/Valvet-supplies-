-- Velvet V16 incremental migration. Run in staging first; backup before production.
-- Preserves auth accounts, order history, confirmed stock, photos and mail queue.
BEGIN;
CREATE TABLE IF NOT EXISTS public.velvet16_suppliers(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 name text NOT NULL CHECK(length(btrim(name)) BETWEEN 1 AND 300),
 contact text NOT NULL DEFAULT '', email text NOT NULL DEFAULT '', phone text NOT NULL DEFAULT '',
 address text NOT NULL DEFAULT '', notes text NOT NULL DEFAULT '',
 active boolean NOT NULL DEFAULT true, updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.velvet13_products
 ADD COLUMN IF NOT EXISTS name_ar text,
 ADD COLUMN IF NOT EXISTS name_es text,
 ADD COLUMN IF NOT EXISTS pack text NOT NULL DEFAULT '',
 ADD COLUMN IF NOT EXISTS active boolean NOT NULL DEFAULT true,
 ADD COLUMN IF NOT EXISTS reorder_level integer NOT NULL DEFAULT 5 CHECK(reorder_level BETWEEN 0 AND 100000000),
 ADD COLUMN IF NOT EXISTS location text NOT NULL DEFAULT '',
 ADD COLUMN IF NOT EXISTS supplier_id uuid REFERENCES public.velvet16_suppliers(id);
CREATE TABLE IF NOT EXISTS public.velvet16_customer_profiles(
 id uuid PRIMARY KEY REFERENCES auth.users(id),
 name text NOT NULL DEFAULT '', company text NOT NULL DEFAULT '', phone text NOT NULL DEFAULT '',
 address text NOT NULL DEFAULT '', notes text NOT NULL DEFAULT '',
 updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.velvet16_stock_log(
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 sku text NOT NULL REFERENCES public.velvet13_products(sku),
 before_qty integer, after_qty integer,
 reason text NOT NULL, order_id uuid REFERENCES public.orders(id),
 actor_id uuid, created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.velvet16_suppliers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.velvet16_customer_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.velvet16_stock_log ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.velvet16_suppliers,public.velvet16_customer_profiles,public.velvet16_stock_log FROM PUBLIC,anon,authenticated;

-- The selected verified company owner must also have been enrolled in owners.
-- No email-based self-promotion, no grant to anonymous users.
CREATE OR REPLACE FUNCTION public.velvet16_is_owner() RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog,public AS $$
 SELECT EXISTS(SELECT 1 FROM public.owners o JOIN auth.users u ON u.id=o.id
  WHERE o.id=auth.uid() AND lower(u.email)='velvetusa@outlook.com' AND u.email_confirmed_at IS NOT NULL)
$$;
REVOKE ALL ON FUNCTION public.velvet16_is_owner() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.velvet16_is_owner() TO authenticated;
DROP POLICY IF EXISTS owner_self ON public.owners;
CREATE POLICY owner_self ON public.owners FOR SELECT TO authenticated USING(id=auth.uid() AND public.velvet16_is_owner());
DROP POLICY IF EXISTS read_orders ON public.orders;
CREATE POLICY read_orders ON public.orders FOR SELECT TO authenticated USING(customer_id=auth.uid() OR public.velvet16_is_owner());
DROP POLICY IF EXISTS velvet13_catalog_read ON public.velvet13_products;
CREATE POLICY velvet13_catalog_read ON public.velvet13_products FOR SELECT TO authenticated USING(public.velvet16_is_owner());
DROP POLICY IF EXISTS photo_read ON public.product_photos;
CREATE POLICY photo_read ON public.product_photos FOR SELECT TO authenticated USING(verified OR public.velvet16_is_owner());
-- Disable the legacy write API; it could silently overwrite stock without an audit trail.
REVOKE ALL ON FUNCTION public.velvet13_update_product(text,integer,text,text,boolean) FROM PUBLIC,anon,authenticated;

UPDATE public.velvet13_products p SET name_ar=coalesce(p.name_ar,v.ar), name_es=coalesce(p.name_es,v.es), pack=CASE WHEN p.name_ar IS NULL AND p.name_es IS NULL AND p.pack='' THEN v.pack ELSE p.pack END FROM (VALUES
('VT-0001','[1,000 قطعة] شوك بلاستيكية PP ثقيلة غير مغلفة | أسود','[1,000 unidades] Tenedores de plástico PP resistentes sin envolver | Negro','1,000 Ct'),
('VT-0002','[1,000 قطعة] شوك بلاستيكية PP ثقيلة غير مغلفة | أبيض','[1,000 unidades] Tenedores de plástico PP resistentes sin envolver | Blanco','1,000 Ct'),
('VT-0003','[1,000 قطعة] شوك بلاستيكية PP ثقيلة مغلفة | أسود','[1,000 unidades] Tenedores de plástico PP resistentes envueltos | Negro','1,000 Ct'),
('VT-0004','[1,000 قطعة] شوك بلاستيكية PP ثقيلة مغلفة | أبيض','[1,000 unidades] Tenedores de plástico PP resistentes envueltos | Blanco','1,000 Ct'),
('VT-0005','[1,000 قطعة] شوك بلاستيكية PP متوسطة غير مغلفة | أبيض','[1,000 unidades] Tenedores de plástico PP de resistencia media sin envolver | Blanco','1,000 Ct'),
('VT-0006','[1,000 قطعة] سكاكين بلاستيكية PP ثقيلة غير مغلفة | أسود','[1,000 unidades] Cuchillos de plástico PP resistentes sin envolver | Negro','1,000 Ct'),
('VT-0007','[1,000 قطعة] سكاكين بلاستيكية PP ثقيلة غير مغلفة | أبيض','[1,000 unidades] Cuchillos de plástico PP resistentes sin envolver | Blanco','1,000 Ct'),
('VT-0008','[1,000 قطعة] سكاكين بلاستيكية PP ثقيلة مغلفة | أسود','[1,000 unidades] Cuchillos de plástico PP resistentes envueltos | Negro','1,000 Ct'),
('VT-0009','[1,000 قطعة] سكاكين بلاستيكية PP ثقيلة مغلفة | أبيض','[1,000 unidades] Cuchillos de plástico PP resistentes envueltos | Blanco','1,000 Ct'),
('VT-0010','[1,000 قطعة] سكاكين بلاستيكية PP متوسطة غير مغلفة | أبيض','[1,000 unidades] Cuchillos de plástico PP de resistencia media sin envolver | Blanco','1,000 Ct'),
('VT-0011','[1,000 قطعة] ملاعق شاي بلاستيكية PP ثقيلة غير مغلفة | أسود','[1,000 unidades] Cucharitas de té de plástico PP resistentes sin envolver | Negro','1,000 Ct'),
('VT-0012','[1,000 قطعة] ملاعق شاي بلاستيكية PP ثقيلة غير مغلفة | أبيض','[1,000 unidades] Cucharitas de té de plástico PP resistentes sin envolver | Blanco','1,000 Ct'),
('VT-0013','[1,000 قطعة] ملاعق شاي بلاستيكية PP ثقيلة مغلفة | أسود','[1,000 unidades] Cucharitas de té de plástico PP resistentes envueltas | Negro','1,000 Ct'),
('VT-0014','[1,000 قطعة] ملاعق شاي بلاستيكية PP ثقيلة مغلفة | أبيض','[1,000 unidades] Cucharitas de té de plástico PP resistentes envueltas | Blanco','1,000 Ct'),
('VT-0015','[1,000 قطعة] ملاعق شاي بلاستيكية PP متوسطة غير مغلفة | أبيض','[1,000 unidades] Cucharitas de té de plástico PP de resistencia media sin envolver | Blanco','1,000 Ct'),
('VT-0016','[1,000 قطعة] ملاعق شوربة بلاستيكية PP ثقيلة غير مغلفة | أبيض','[1,000 unidades] Cucharas soperas de plástico PP resistentes sin envolver | Blanco','1,000 Ct'),
('VT-0017','[1,000 قطعة] ملاعق شوربة بلاستيكية PP ثقيلة غير مغلفة | أسود','[1,000 unidades] Cucharas soperas de plástico PP resistentes sin envolver | Negro','1,000 Ct'),
('VT-0018','[500 قطعة] أطقم أدوات مائدة بلاستيكية PP متوسطة مع الملح والفلفل | أبيض','[500 unidades] Juegos de cubiertos de plástico PP de resistencia media con sal y pimienta | Blanco','500 Ct'),
('VT-0019','[250 قطعة] أطقم أدوات مائدة بلاستيكية PP متوسطة مع الملح والفلفل | أبيض','[250 unidades] Juegos de cubiertos de plástico PP de resistencia media con sal y pimienta | Blanco','250 Ct'),
('VT-0020','[250 قطعة] أطقم أدوات مائدة بلاستيكية PP ثقيلة مع الملح والفلفل | أسود','[250 unidades] Juegos de cubiertos de plástico PP resistentes con sal y pimienta | Negro','250 Ct'),
('VT-0021','[100 قطعة] 17.5" × 15.5" طقم أدوات مائدة بلاستيكية PS فائقة المتانة مع منديل ملفوف مسبقًا بملمس الكتان | أسود','[100 unidades] 17.5" × 15.5" Juego de cubiertos de plástico PS extrarresistentes y servilleta preenrollada de tacto lino | Negro','100 Ct'),
('VT-0022','[150 قطعة] 9" x 6" عبوات PP مدعمة بالمعادن بغطاء مفصلي قابلة للتسخين بالميكروويف | أسود','[150 unidades] 9" x 6" Envases articulados de PP con carga mineral aptos para microondas | Negro','150ct'),
('VT-0023','[150 قطعة] 8" x 8" عبوات طعام PP مدعمة بالمعادن بغطاء مفصلي قابلة للتسخين بالميكروويف | 3 أقسام | أسود','[150 unidades] 8" x 8" Envases para alimentos de PP con carga mineral y tapa articulada aptos para microondas | 3 compartimentos | Negro','150ct'),
('VT-0024','[150 قطعة] 8" x 8" عبوات طعام PP مدعمة بالمعادن بغطاء مفصلي قابلة للتسخين بالميكروويف | قسم واحد | أسود','[150 unidades] 8" x 8" Envases para alimentos de PP con carga mineral y tapa articulada aptos para microondas | 1 compartimento | Negro','150ct'),
('VT-0025','[150 قطعة] 9" x 9" عبوات طعام PP مدعمة بالمعادن بغطاء مفصلي قابلة للتسخين بالميكروويف | 3 أقسام | أسود','[150 unidades] 9" x 9" Envases para alimentos de PP con carga mineral y tapa articulada aptos para microondas | 3 compartimentos | Negro','150ct'),
('VT-0026','[150 قطعة] 9" x 9" عبوات طعام PP مدعمة بالمعادن بغطاء مفصلي قابلة للتسخين بالميكروويف | قسم واحد | أسود','[150 unidades] 9" x 9" Envases para alimentos de PP con carga mineral y tapa articulada aptos para microondas | 1 compartimento | Negro','150ct'),
('VT-0027','[250 قطعة] 6" x 6" عبوات PP مدعمة بالمعادن بغطاء مفصلي قابلة للتسخين بالميكروويف | أسود','[250 unidades] 6" x 6" Envases articulados de PP con carga mineral aptos para microondas | Negro','250ct'),
('VT-0028','[150 قطعة] 9" x 6" عبوات PP مدعمة بالمعادن بغطاء مفصلي قابلة للتسخين بالميكروويف | أبيض','[150 unidades] 9" x 6" Envases articulados de PP con carga mineral aptos para microondas | Blanco','150ct'),
('VT-0029','[150 قطعة] 8" x 8" عبوات طعام PP مدعمة بالمعادن بغطاء مفصلي قابلة للتسخين بالميكروويف | 3 أقسام | أبيض','[150 unidades] 8" x 8" Envases para alimentos de PP con carga mineral y tapa articulada aptos para microondas | 3 compartimentos | Blanco','150ct'),
('VT-0030','[150 قطعة] 8" x 8" عبوات طعام PP مدعمة بالمعادن بغطاء مفصلي قابلة للتسخين بالميكروويف | قسم واحد | أبيض','[150 unidades] 8" x 8" Envases para alimentos de PP con carga mineral y tapa articulada aptos para microondas | 1 compartimento | Blanco','150ct'),
('VT-0031','[150 قطعة] 9" x 9" عبوات طعام PP مدعمة بالمعادن بغطاء مفصلي قابلة للتسخين بالميكروويف | 3 أقسام | أبيض','[150 unidades] 9" x 9" Envases para alimentos de PP con carga mineral y tapa articulada aptos para microondas | 3 compartimentos | Blanco','150ct'),
('VT-0032','[150 قطعة] 9" x 9" عبوات طعام PP مدعمة بالمعادن بغطاء مفصلي قابلة للتسخين بالميكروويف | قسم واحد | أبيض','[150 unidades] 9" x 9" Envases para alimentos de PP con carga mineral y tapa articulada aptos para microondas | 1 compartimento | Blanco','150ct'),
('VT-0033','[250 قطعة] 6" x 6" عبوات PP مدعمة بالمعادن بغطاء مفصلي قابلة للتسخين بالميكروويف | أبيض','[250 unidades] 6" x 6" Envases articulados de PP con carga mineral aptos para microondas | Blanco','250ct'),
('VT-0034','[150 قطعة] 9" x 9" x 3" عبوات طعام PP عالية الجودة بغطاء مفصلي | 3 أقسام | أسود وغطاء شفاف','[150 unidades] 9" x 9" x 3" Envases de alimentos PP premium con tapa articulada | 3 compartimentos | Negro con tapa transparente','150ct'),
('VT-0035','[150 قطعة] 9" x 9" x 3" عبوات طعام PP عالية الجودة بغطاء مفصلي | قسم واحد | أسود وغطاء شفاف','[150 unidades] 9" x 9" x 3" Envases de alimentos PP premium con tapa articulada | 1 compartimento | Negro con tapa transparente','150ct'),
('VT-0036','[150 قطعة] 8" x 8" x 3" عبوات طعام PP عالية الجودة بغطاء مفصلي | 3 أقسام | أسود وغطاء شفاف','[150 unidades] 8" x 8" x 3" Envases de alimentos PP premium con tapa articulada | 3 compartimentos | Negro con tapa transparente','150ct'),
('VT-0037','[150 قطعة] 8" x 8" x 3" عبوات طعام PP عالية الجودة بغطاء مفصلي | قسم واحد | أسود وغطاء شفاف','[150 unidades] 8" x 8" x 3" Envases de alimentos PP premium con tapa articulada | 1 compartimento | Negro con tapa transparente','150ct'),
('VT-0038','[240 قطعة] 6" x 6" عبوات طعام بلاستيكية PS بغطاء مفصلي | شفاف','[240 unidades] 6" x 6" Envases de alimentos de plástico PS con tapa articulada | Transparente','240ct'),
('VT-0039','[240 قطعة] 5" x 5.5" عبوات طعام بلاستيكية PS بغطاء مفصلي | شفاف','[240 unidades] 5" x 5.5" Envases de alimentos de plástico PS con tapa articulada | Transparente','240ct'),
('VT-0040','Dart 205HT1 9" x 6" x 3" عبوة فوم للتيك أواي بغطاء مفصلي مثقّب - 200/كرتونة أبيض','Dart 205HT1 9" x 6" x 3" Envase de espuma para llevar con tapa articulada perforada - 200/caja Blanco','200 / Case'),
('VT-0041','Dart 90HT3R 9" x 9" x 3" عبوة فوم مربعة للتيك أواي بغطاء مفصلي مثقّب - 200/كرتونة 3 أقسام أبيض','Dart 90HT3R 9" x 9" x 3" Envase cuadrado de espuma para llevar con tapa articulada perforada - 200/caja 3 compartimentos Blanco','200 / Case'),
('VT-0042','Dart 90HT1R 9" x 9" x 3" عبوة فوم مربعة للتيك أواي بغطاء مفصلي مثقّب - 200/كرتونة قسم واحد أبيض','Dart 90HT1R 9" x 9" x 3" Envase cuadrado de espuma para llevar con tapa articulada perforada - 200/caja 1 compartimento Blanco','200 / Case'),
('VT-0043','Dart 85HT1R 8" x 8" x 3" عبوة فوم مربعة للتيك أواي بغطاء مفصلي مثقّب - 200/كرتونة قسم واحد أبيض','Dart 85HT1R 8" x 8" x 3" Envase cuadrado de espuma para llevar con tapa articulada perforada - 200/caja 1 compartimento Blanco','200 / Case'),
('VT-0044','Dart 85HT3R 8" x 8" x 3" عبوة فوم مربعة للتيك أواي بغطاء مفصلي مثقّب - 200/كرتونة 3 أقسام أبيض','Dart 85HT3R 8" x 8" x 3" Envase cuadrado de espuma para llevar con tapa articulada perforada - 200/caja 3 compartimentos Blanco','200 / Case'),
('VT-0045','Dart 60HT1 6" x 6" x 3" عبوة فوم بيضاء بغطاء مفصلي - 500/كرتونة','Dart 60HT1 6" x 6" x 3" Envase de espuma blanco con tapa articulada - 500/caja','500 / Case'),
('VT-0046','Dart 90HT3R 9" x 9" x 3" عبوة فوم مربعة للتيك أواي بغطاء مفصلي مثقّب - 200/كرتونة 3 أقسام أسود','Dart 90HT3R 9" x 9" x 3" Envase cuadrado de espuma para llevar con tapa articulada perforada - 200/caja 3 compartimentos Negro','200 / Case'),
('VT-0047','Dart 90HT1R 9" x 9" x 3" عبوة فوم مربعة للتيك أواي بغطاء مفصلي مثقّب - 200/كرتونة قسم واحد أسود','Dart 90HT1R 9" x 9" x 3" Envase cuadrado de espuma para llevar con tapa articulada perforada - 200/caja 1 compartimento Negro','200 / Case'),
('VT-0048','Dart 85HT1R 8" x 8" x 3" عبوة فوم مربعة للتيك أواي بغطاء مفصلي مثقّب - 200/كرتونة قسم واحد أسود','Dart 85HT1R 8" x 8" x 3" Envase cuadrado de espuma para llevar con tapa articulada perforada - 200/caja 1 compartimento Negro','200 / Case'),
('VT-0049','Dart 85HT3R 8" x 8" x 3" عبوة فوم مربعة للتيك أواي بغطاء مفصلي مثقّب - 200/كرتونة 3 أقسام أسود','Dart 85HT3R 8" x 8" x 3" Envase cuadrado de espuma para llevar con tapa articulada perforada - 200/caja 3 compartimentos Negro','200 / Case'),
('VT-0050','Dart 60HT1 6" x 6" x 3" عبوة فوم سوداء بغطاء مفصلي - 500/كرتونة','Dart 60HT1 6" x 6" x 3" Envase de espuma negro con tapa articulada - 500/caja','500 / Case'),
('VT-0051','Dart 50HT1 5" x 5" x 3" عبوة فوم بيضاء بغطاء مفصلي - 500/كرتونة','Dart 50HT1 5" x 5" x 3" Envase de espuma blanco con tapa articulada - 500/caja','500 / Case'),
('VT-0052','[400 قطعة] 10" أطباق PP مدعمة بالمعادن | 3 أقسام | دائري | أبيض','[400 unidades] 10" Platos de PP con carga mineral | 3 compartimentos | Redondo | Blanco','400ct'),
('VT-0053','[400 قطعة] 10" أطباق PP مدعمة بالمعادن | قسم واحد | دائري | أبيض','[400 unidades] 10" Platos de PP con carga mineral | 1 compartimento | Redondo | Blanco','400ct'),
('VT-0054','[400 قطعة] 9" أطباق PP مدعمة بالمعادن | 3 أقسام | دائري | أبيض','[400 unidades] 9" Platos de PP con carga mineral | 3 compartimentos | Redondo | Blanco','400ct'),
('VT-0055','[400 قطعة] 9" أطباق PP مدعمة بالمعادن | قسم واحد | دائري | أبيض','[400 unidades] 9" Platos de PP con carga mineral | 1 compartimento | Redondo | Blanco','400ct'),
('VT-0056','[1000 قطعة] 6" أطباق باجاس قابلة للتحويل إلى سماد | دائري | طبيعي','[1000 unidades] 6" Platos de bagazo compostables | Redondo | Natural','1000ct'),
('VT-0057','[500 قطعة] 12.5" x 10" أطباق باجاس قابلة للتحويل إلى سماد | بيضاوي | طبيعي','[500 unidades] 12.5" x 10" Platos de bagazo compostables | Ovalado | Natural','500ct'),
('VT-0058','[500 قطعة] 8.5" x 10" أطباق باجاس قابلة للتحويل إلى سماد | بيضاوي | طبيعي','[500 unidades] 8.5" x 10" Platos de bagazo compostables | Ovalado | Natural','500ct'),
('VT-0059','[150 قطعة] 16 أونصة وعاء سلطة PET مع غطاء | شفاف','[150 unidades] 16 oz Ensaladera PET con tapa | Transparente','150ct'),
('VT-0060','[150 قطعة] 24 أونصة وعاء سلطة PET مع غطاء | شفاف','[150 unidades] 24 oz Ensaladera PET con tapa | Transparente','150ct'),
('VT-0061','[150 قطعة] 32 أونصة وعاء سلطة PET مع غطاء | شفاف','[150 unidades] 32 oz Ensaladera PET con tapa | Transparente','150ct'),
('VT-0062','[150 قطعة] 16 أونصة عبوات تيك أواي بلاستيكية PP قابلة للميكروويف مع أغطية | دائري | أسود','[150 unidades] 16 oz Envases para llevar de plástico PP aptos para microondas con tapas | Redondo | Negro','150ct'),
('VT-0063','[150 قطعة] 24 أونصة عبوات تيك أواي بلاستيكية PP قابلة للميكروويف مع أغطية | دائري | أسود','[150 unidades] 24 oz Envases para llevar de plástico PP aptos para microondas con tapas | Redondo | Negro','150ct'),
('VT-0064','[150 قطعة] 32 أونصة عبوات تيك أواي بلاستيكية PP قابلة للميكروويف مع أغطية | دائري | أسود','[150 unidades] 32 oz Envases para llevar de plástico PP aptos para microondas con tapas | Redondo | Negro','150ct'),
('VT-0065','[150 قطعة] 48 أونصة عبوات تيك أواي بلاستيكية PP قابلة للميكروويف مع أغطية | دائري | أسود','[150 unidades] 48 oz Envases para llevar de plástico PP aptos para microondas con tapas | Redondo | Negro','150ct'),
('VT-0066','[1,000 قطعة] 9 أونصة أكواب PET للمشروبات الباردة | 92 مم | شفاف','[1,000 unidades] 9 oz Vasos PET para bebidas frías | 92 mm | Transparente','1,000 ct'),
('VT-0067','[1,000 قطعة] 12 أونصة أكواب PET للمشروبات الباردة | 98 مم | شفاف','[1,000 unidades] 12 oz Vasos PET para bebidas frías | 98 mm | Transparente','1,000 ct'),
('VT-0068','[1,000 قطعة] 16 أونصة أكواب PET للمشروبات الباردة | 98 مم | شفاف','[1,000 unidades] 16 oz Vasos PET para bebidas frías | 98 mm | Transparente','1,000 ct'),
('VT-0069','[600 قطعة] 20 أونصة أكواب PET للمشروبات الباردة | 98 مم | شفاف','[600 unidades] 20 oz Vasos PET para bebidas frías | 98 mm | Transparente','600 ct'),
('VT-0070','[600 قطعة] 24 أونصة أكواب PET للمشروبات الباردة | 98 مم | شفاف','[600 unidades] 24 oz Vasos PET para bebidas frías | 98 mm | Transparente','600 ct'),
('VT-0071','[300 قطعة] 32 أونصة أكواب PET للمشروبات الباردة | 107 مم | شفاف','[300 unidades] 32 oz Vasos PET para bebidas frías | 107 mm | Transparente','300 ct'),
('VT-0072','[500 قطعة] 24 أونصة أكواب PP طويلة عالية الجودة | 90 مم | أبيض مطفي','[500 unidades] 24 oz Vasos altos de PP premium | 90 mm | Blanco esmerilado','500 ct'),
('VT-0073','[1,000 قطعة] 98 مم أغطية PET مسطحة | شفاف | لأكواب PET سعة 12–24 أونصة','[1,000 unidades] 98 mm Tapas planas PET | Transparente | Para vasos PET de 12–24 oz','1,000 ct'),
('VT-0074','[1,000 قطعة] 98 مم أغطية PET مقببة بفتحة 1" | شفاف | لأكواب PET سعة 12–24 أونصة','[1,000 unidades] 98 mm Tapas domo PET con abertura de 1" | Transparente | Para vasos PET de 12–24 oz','1,000 ct'),
('VT-0075','[1,000 قطعة] 90 مم أغطية مقببة بلاستيكية PP للشرب | أبيض | للأكواب الطويلة PP عالية الجودة','[1,000 unidades] 90 mm Tapas domo de plástico PP con boquilla | Blanco | Para vasos altos de PP premium','1,000 ct'),
('VT-0076','8 أونصة كوب ورقي طويل أبيض مطلي بالبولي للمشروبات الساخنة - 1,000/كرتونة','8 oz Vaso alto blanco de papel revestido de poli para bebidas calientes - 1,000/caja','1,000 / Case'),
('VT-0077','12 أونصة كوب ورقي أبيض مطلي بالبولي للمشروبات الساخنة - 1,000/كرتونة','12 oz Vaso blanco de papel revestido de poli para bebidas calientes - 1,000/caja','1,000 / Case'),
('VT-0078','16 أونصة كوب ورقي أبيض مطلي بالبولي للمشروبات الساخنة - 1,000/كرتونة','16 oz Vaso blanco de papel revestido de poli para bebidas calientes - 1,000/caja','1,000 / Case'),
('VT-0079','20 أونصة كوب ورقي أبيض مطلي بالبولي للمشروبات الساخنة - 600/كرتونة','20 oz Vaso blanco de papel revestido de poli para bebidas calientes - 600/caja','600 / Case'),
('VT-0080','24 أونصة كوب ورقي أبيض أحادي الجدار مطلي بالبولي للمشروبات الساخنة - 500/كرتونة','24 oz Vaso blanco de papel revestido de poli de pared simple para bebidas calientes - 500/caja','500 / Case'),
('VT-0081','غطاء أبيض للسفر لأكواب ورقية ساخنة سعة 10-24 أونصة أكواب قياسية و 8 أونصة أكواب قصيرة - 1,000/كرتونة','Tapa blanca de viaje para vasos de papel calientes de 10-24 oz vasos estándar y 8 oz vasos bajos - 1,000/caja','1,000 / Case'),
('VT-0082','غطاء أسود للسفر لأكواب ورقية ساخنة سعة 10-24 أونصة أكواب قياسية و 8 أونصة أكواب قصيرة - 1,000/كرتونة','Tapa negra de viaje para vasos de papel calientes de 10-24 oz vasos estándar y 8 oz vasos bajos - 1,000/caja','1,000 / Case'),
('VT-0083','10-20 أونصة كم كرافت لكوب القهوة - 1,200/كرتونة','10-20 oz Funda kraft para vaso de café - 1,200/caja','1,200 / Case'),
('VT-0084','حامل 4 أكواب من الألياف المشكلة - 300/كرتونة','Portavasos de fibra moldeada para 4 vasos - 300/caja','300 / Case'),
('VT-0085','Dart 12 أونصة كوب فوم أبيض قابل للتخصيص - 1,000/كرتونة','Dart 12 oz Vaso de espuma blanco personalizable - 1,000/caja','1,000 / Case'),
('VT-0086','Dart 16 أونصة كوب فوم أبيض قابل للتخصيص - 1,000/كرتونة','Dart 16 oz Vaso de espuma blanco personalizable - 1,000/caja','1,000 / Case'),
('VT-0087','Dart 20 أونصة كوب فوم أبيض قابل للتخصيص - 500/كرتونة','Dart 20 oz Vaso de espuma blanco personalizable - 500/caja','500 / Case'),
('VT-0088','Dart 24 أونصة كوب فوم أبيض قابل للتخصيص - 500/كرتونة','Dart 24 oz Vaso de espuma blanco personalizable - 500/caja','500 / Case'),
('VT-0089','Dart 32 أونصة كوب فوم أبيض للسفر قابل للتخصيص - 400/كرتونة','Dart 32 oz Vaso de viaje de espuma blanco personalizable - 400/caja','400 / Case'),
('VT-0090','[1,2000 قطعة] 7.8" شفاطات جامبو مغلفة بالورق | شفاف','[1,2000 unidades] 7.8" Pajillas jumbo envueltas en papel | Transparente','1,2000ct'),
('VT-0091','[2,000 قطعة] 10.25" شفاط عملاق مغلف بالورق | أسود','[2,000 unidades] 10.25" Pajilla gigante envuelta en papel | Negro','2,000ct'),
('VT-0092','9" شفاط بوبا نيون عريض جدًا مدبب ومغلف - 1,600/كرتونة','9" Pajilla de boba neón extra ancha, puntiaguda y envuelta - 1,600/caja','1,600 / Case'),
('VT-0093','Dart 6SJ12 6 أونصة عبوة طعام فوم بيضاء قابلة للتخصيص - 1,000/كرتونة','Dart 6SJ12 6 oz Envase de espuma blanco personalizable para alimentos - 1,000/caja','1,000 / Case'),
('VT-0094','Dart 4J6 4 أونصة عبوة طعام فوم بيضاء قابلة للتخصيص - 1,000/كرتونة','Dart 4J6 4 oz Envase de espuma blanco personalizable para alimentos - 1,000/caja','1,000 / Case'),
('VT-0095','Dart 8SJ12 8 أونصة عبوة طعام فوم بيضاء قصيرة قابلة للتخصيص - 1,000/كرتونة','Dart 8SJ12 8 oz Envase de espuma blanco bajo personalizable para alimentos - 1,000/caja','1,000 / Case'),
('VT-0096','Dart 12SJ20 12 أونصة عبوة طعام فوم بيضاء قابلة للتخصيص - 500/كرتونة','Dart 12SJ20 12 oz Envase de espuma blanco personalizable para alimentos - 500/caja','500 / Case'),
('VT-0097','Dart 3.5, 4, و 6 أونصة غطاء أبيض بفتحات تهوية - 1,000/كرتونة','Dart 3.5, 4, y 6 oz Tapa blanca ventilada - 1,000/caja','1,000 / Case'),
('VT-0098','Dart 6, 8, 12, و 14 أونصة غطاء أبيض بفتحات تهوية - 1,000/كرتونة','Dart 6, 8, 12, y 14 oz Tapa blanca ventilada - 1,000/caja','1,000 / Case'),
('VT-0099','[1,000 قطعة] قفازات نيتريل خالية من البودرة | صغير | أسود','[1,000 unidades] Guantes de nitrilo sin polvo | Pequeño | Negro','1,000ct'),
('VT-0100','[1,000 قطعة] قفازات نيتريل خالية من البودرة | متوسط | أسود','[1,000 unidades] Guantes de nitrilo sin polvo | Mediano | Negro','1,000ct'),
('VT-0101','[1,000 قطعة] قفازات نيتريل خالية من البودرة | كبير | أسود','[1,000 unidades] Guantes de nitrilo sin polvo | Grande | Negro','1,000ct'),
('VT-0102','[1,000 قطعة] قفازات نيتريل خالية من البودرة | كبير جدًا | أسود','[1,000 unidades] Guantes de nitrilo sin polvo | Extra grande | Negro','1,000ct'),
('VT-0103','[1,000 قطعة] قفازات فينيل خالية من البودرة | صغير | شفاف','[1,000 unidades] Guantes de vinilo sin polvo | Pequeño | Transparente','1,000ct'),
('VT-0104','[1,000 قطعة] قفازات فينيل خالية من البودرة | متوسط | شفاف','[1,000 unidades] Guantes de vinilo sin polvo | Mediano | Transparente','1,000ct'),
('VT-0105','[1,000 قطعة] قفازات فينيل خالية من البودرة | كبير | شفاف','[1,000 unidades] Guantes de vinilo sin polvo | Grande | Transparente','1,000ct'),
('VT-0106','[1,000 قطعة] قفازات فينيل خالية من البودرة | كبير جدًا | شفاف','[1,000 unidades] Guantes de vinilo sin polvo | Extra grande | Transparente','1,000ct'),
('VT-0107','قفازات TPE للاستعمال مرة واحدة لخدمات الطعام بسماكة 1.8 مل - كبير - 5,000/كرتونة','Guantes desechables TPE para alimentos de 1.8 mil de grosor - Grande - 5,000/caja','5,000 / Case'),
('VT-0108','قفازات بولي للاستعمال مرة واحدة بسماكة 1 مل - كبير لخدمات الطعام - 5000/كرتونة','Guantes desechables de polietileno de 1 mil de grosor - Grande para servicio de alimentos - 5000/caja','5000 / case'),
('VT-0109','غلاف بلاستيكي لخدمات الطعام مع قاطع مسنن 12" x 2000''','Película para alimentos con cortador dentado 12" x 2000''',''),
('VT-0110','غلاف بلاستيكي لخدمات الطعام مع قاطع مسنن 18" x 2000''','Película para alimentos con cortador dentado 18" x 2000''',''),
('VT-0111','غلاف بلاستيكي لخدمات الطعام مع قاطع مسنن 24" x 2000''','Película para alimentos con cortador dentado 24" x 2000''',''),
('VT-0112','[1 قطعة] 18" x 1000'' لفة ورق ألومنيوم عالية المتانة','[1 unidades] 18" x 1000'' Rollo de papel de aluminio resistente','1ct'),
('VT-0113','[1 قطعة] 18" x 500'' لفة ورق ألومنيوم عالية المتانة','[1 unidades] 18" x 500'' Rollo de papel de aluminio resistente','1ct'),
('VT-0114','[1 قطعة] 18" x 500'' لفة ورق ألومنيوم فائقة المتانة','[1 unidades] 18" x 500'' Rollo de papel de aluminio extrarresistente','1ct'),
('VT-0115','[1 قطعة] 12" x 500'' لفة ورق ألومنيوم عادية المتانة','[1 unidades] 12" x 500'' Rollo de papel de aluminio de resistencia normal','1ct'),
('VT-0116','[1 قطعة] 24" x 500'' لفة ورق ألومنيوم عالية المتانة','[1 unidades] 24" x 500'' Rollo de papel de aluminio resistente','1ct'),
('VT-0117','[500 قطعة] 7" صواني ورق ألومنيوم متوسطة السماكة | دائري','[500 unidades] 7" Bandejas de papel de aluminio de grosor estándar | Redondo','500 ct'),
('VT-0118','[500 قطعة] 8" صواني ورق ألومنيوم متوسطة السماكة | دائري','[500 unidades] 8" Bandejas de papel de aluminio de grosor estándar | Redondo','500 ct'),
('VT-0119','[500 قطعة] 9" صواني ورق ألومنيوم متوسطة السماكة | دائري','[500 unidades] 9" Bandejas de papel de aluminio de grosor estándar | Redondo','500 ct'),
('VT-0120','[500 قطعة] 7" أغطية OPS مقببة لصواني الألومنيوم | دائري | شفاف','[500 unidades] 7" Tapas domo OPS para bandejas de aluminio | Redondo | Transparente','500 ct'),
('VT-0121','[500 قطعة] 8" أغطية OPS مقببة لصواني الألومنيوم | دائري | شفاف','[500 unidades] 8" Tapas domo OPS para bandejas de aluminio | Redondo | Transparente','500 ct'),
('VT-0122','[500 قطعة] 9" أغطية OPS مقببة لصواني الألومنيوم | دائري | شفاف','[500 unidades] 9" Tapas domo OPS para bandejas de aluminio | Redondo | Transparente','500 ct'),
('VT-0123','[50 قطعة] صينية ألومنيوم لطاولة البخار بالحجم الكامل 2.91" عمق | عميق','[50 unidades] Bandeja de aluminio de mesa de vapor tamaño completo 2.91" Profundidad | Profundo','50 ct'),
('VT-0124','[100 قطعة] صينية ألومنيوم لطاولة البخار بنصف الحجم 2.48" عمق | عميق','[100 unidades] Bandeja de aluminio de mesa de vapor tamaño medio 2.48" Profundidad | Profundo','100 ct'),
('VT-0125','[100 قطعة] صينية ألومنيوم لطاولة البخار بنصف الحجم 1.65" عمق | ضحل','[100 unidades] Bandeja de aluminio de mesa de vapor tamaño medio 1.65" Profundidad | Poco profundo','100 ct'),
('VT-0126','[100 قطعة] غطاء صينية ألومنيوم لطاولة البخار بنصف الحجم','[100 unidades] Tapa para bandeja de aluminio de mesa de vapor tamaño medio','100 ct'),
('VT-0127','[50 قطعة] غطاء صينية ألومنيوم لطاولة البخار بالحجم الكامل','[50 unidades] Tapa para bandeja de aluminio de mesa de vapor tamaño completo','50 ct'),
('VT-0128','[3,000 ورقة] 9" x 10.75" صفائح ألومنيوم للسحب الفردي لخدمات الطعام','[3,000 hojas] 9" x 10.75" Hojas de aluminio de extracción individual para servicio de alimentos','3,000 Sheets'),
('VT-0129','12" x 10.75" صفائح ألومنيوم للسحب الفردي لخدمات الطعام','12" x 10.75" Hojas de aluminio de extracción individual para servicio de alimentos',''),
('VT-0130','10 3/4" x 14" صفائح ألومنيوم عازلة لتغليف الساندويتشات','10 3/4" x 14" Hojas aislantes de aluminio para envolver sándwiches',''),
('VT-0131','[2,500 قطعة] 1 أونصة أكواب حصص بلاستيكية PP | شفاف','[2,500 unidades] 1 oz Vasos para porciones de plástico PP | Transparente','2,500ct'),
('VT-0132','[2,500 قطعة] 1.5 أونصة أكواب حصص بلاستيكية PP | شفاف','[2,500 unidades] 1.5 oz Vasos para porciones de plástico PP | Transparente','2,500ct'),
('VT-0133','[2,500 قطعة] 2 أونصة أكواب حصص بلاستيكية PP | شفاف','[2,500 unidades] 2 oz Vasos para porciones de plástico PP | Transparente','2,500ct'),
('VT-0134','[2,500 قطعة] 3.25 أونصة أكواب حصص بلاستيكية PP | شفاف','[2,500 unidades] 3.25 oz Vasos para porciones de plástico PP | Transparente','2,500ct'),
('VT-0135','[2,500 قطعة] 4 أونصة أكواب حصص بلاستيكية PP | شفاف','[2,500 unidades] 4 oz Vasos para porciones de plástico PP | Transparente','2,500ct'),
('VT-0136','[2,500 قطعة] 1 أونصة أكواب حصص بلاستيكية PP | أسود','[2,500 unidades] 1 oz Vasos para porciones de plástico PP | Negro','2,500ct'),
('VT-0137','[2,500 قطعة] 2 أونصة أكواب حصص بلاستيكية PP | أسود','[2,500 unidades] 2 oz Vasos para porciones de plástico PP | Negro','2,500ct'),
('VT-0138','[2,500 قطعة] 3.25 أونصة أكواب حصص بلاستيكية PP | أسود','[2,500 unidades] 3.25 oz Vasos para porciones de plástico PP | Negro','2,500ct'),
('VT-0139','[2,500 قطعة] 4 أونصة أكواب حصص بلاستيكية PP | أسود','[2,500 unidades] 4 oz Vasos para porciones de plástico PP | Negro','2,500ct'),
('VT-0140','[2,500 قطعة] 1 أونصة أغطية أكواب حصص بلاستيكية PET | شفاف','[2,500 unidades] 1 oz Tapas para vasos de porciones de plástico PET | Transparente','2,500ct'),
('VT-0141','[2,500 قطعة] 1.5 أونصة أغطية أكواب حصص بلاستيكية PET | شفاف','[2,500 unidades] 1.5 oz Tapas para vasos de porciones de plástico PET | Transparente','2,500ct'),
('VT-0142','[2,500 قطعة] 2 أونصة أغطية أكواب حصص بلاستيكية PET | شفاف','[2,500 unidades] 2 oz Tapas para vasos de porciones de plástico PET | Transparente','2,500ct'),
('VT-0143','[2,500 قطعة] 3.25-5 أونصة أغطية أكواب حصص بلاستيكية PET | شفاف','[2,500 unidades] 3.25-5 oz Tapas para vasos de porciones de plástico PET | Transparente','2,500ct'),
('VT-0144','[1,000 قطعة] 1/6 أكياس تي شيرت PS بيضاء عادية مطبوعة "Thank You" بمقاس | 0.47 مل','[1,000 unidades] 1/6 Bolsas tipo camiseta PS blancas de resistencia estándar con "Thank You", tamaño | 0.47 mil','1,000 ct'),
('VT-0145','[250 قطعة] 10" x 6.7" x 12" أكياس تسوق ورق كرافت قابلة للتخصيص بمقابض | طبيعي','[250 unidades] 10" x 6.7" x 12" Bolsas de compra de papel kraft personalizables con asas | Natural','250ct'),
('VT-0146','[250 قطعة] 13" x 7" x 13" أكياس تسوق ورق كرافت قابلة للتخصيص بمقابض | طبيعي','[250 unidades] 13" x 7" x 13" Bolsas de compra de papel kraft personalizables con asas | Natural','250ct'),
('VT-0147','[250 قطعة] 10" x 5" x 13" أكياس تسوق ورق كرافت قابلة للتخصيص بمقابض | طبيعي','[250 unidades] 10" x 5" x 13" Bolsas de compra de papel kraft personalizables con asas | Natural','250ct'),
('VT-0148','[250 قطعة] 13" x 7" x 17" أكياس تسوق ورق كرافت قابلة للتخصيص بمقابض | طبيعي','[250 unidades] 13" x 7" x 17" Bolsas de compra de papel kraft personalizables con asas | Natural','250ct'),
('VT-0149','2 رطل كيس ورق كرافت - 500/ربطة','2 lb Bolsa de papel kraft - 500/paquete','500 / Bundle'),
('VT-0150','4 رطل كيس ورق أبيض - 500/ربطة','4 lb Bolsa de papel blanco - 500/paquete','500 / Bundle'),
('VT-0151','6 رطل كيس ورق أبيض - 500/ربطة','6 lb Bolsa de papel blanco - 500/paquete','500 / Bundle'),
('VT-0152','8 رطل كيس ورق أبيض - 500/ربطة','8 lb Bolsa de papel blanco - 500/paquete','500 / Bundle'),
('VT-0153','[100 قطعة] 55-60 جالون 38" x 58" أكياس قمامة منخفضة الكثافة | 1.2 مل','[100 unidades] 55-60 galón 38" x 58" Bolsas de basura de baja densidad | 1.2 mil','100 ct'),
('VT-0154','[100 قطعة] 33 جالون 38" x 58" أكياس قمامة منخفضة الكثافة | 1.2 مل','[100 unidades] 33 galón 38" x 58" Bolsas de basura de baja densidad | 1.2 mil','100 ct'),
('VT-0155','[100 قطعة] 45 جالون 38" x 58" أكياس قمامة منخفضة الكثافة | 1.2 مل','[100 unidades] 45 galón 38" x 58" Bolsas de basura de baja densidad | 1.2 mil','100 ct'),
('VT-0156','[4 قطعة] 1 جالون منظف أرضيات | برائحة اللافندر','[4 unidades] 1 galón Limpiador de pisos | Aroma de lavanda','4ct'),
('VT-0157','[4 قطعة] 1 جالون منظف قوي للأفران والشوايات','[4 unidades] 1 galón Limpiador potente de hornos y parrillas','4ct'),
('VT-0158','[4 قطعة] صابون Dish One 1 جالون منظف الأواني والمقالي','[4 unidades] Jabón Dish One 1 galón Limpiador de ollas y sartenes','4ct'),
('VT-0159','[6 قطعة] 1 جالون منظف مبيض','[6 unidades] 1 galón Limpiador con lejía','6ct'),
('VT-0160','[3 قطعة] 1 جالون منظف مبيض Clorox','[3 unidades] 1 galón Limpiador con lejía Clorox','3ct'),
('VT-0161','[240 قطعة] 8 أونصة عبوات ديلي بلاستيكية PP عالية المتانة مع أغطية | قابل للميكروويف | شفاف','[240 unidades] 8 oz Envases deli resistentes de plástico PP con tapas | Apto para microondas | Transparente','240ct'),
('VT-0162','[240 قطعة] 12 أونصة عبوات ديلي بلاستيكية PP عالية المتانة مع أغطية | قابل للميكروويف | شفاف','[240 unidades] 12 oz Envases deli resistentes de plástico PP con tapas | Apto para microondas | Transparente','240ct'),
('VT-0163','[240 قطعة] 16 أونصة عبوات ديلي بلاستيكية PP عالية المتانة مع أغطية | قابل للميكروويف | شفاف','[240 unidades] 16 oz Envases deli resistentes de plástico PP con tapas | Apto para microondas | Transparente','240ct'),
('VT-0164','[240 قطعة] 24 أونصة عبوات ديلي بلاستيكية PP عالية المتانة مع أغطية | قابل للميكروويف | شفاف','[240 unidades] 24 oz Envases deli resistentes de plástico PP con tapas | Apto para microondas | Transparente','240ct'),
('VT-0165','[240 قطعة] 32 أونصة عبوات ديلي بلاستيكية PP عالية المتانة مع أغطية | قابل للميكروويف | شفاف','[240 unidades] 32 oz Envases deli resistentes de plástico PP con tapas | Apto para microondas | Transparente','240ct'),
('VT-0166','[3,000 قطعة] 7.8" عيدان طعام خيزران دائرية مغلفة بالبلاستيك','[3,000 unidades] 7.8" Palillos redondos de bambú envueltos en plástico','3,000ct'),
('VT-0167','[2,000 قطعة] 9" زوج عيدان طعام خيزران بعُقد مغلف بالورق','[2,000 unidades] 9" Par de palillos de bambú con nudos envueltos en papel','2,000ct'),
('VT-0168','12" x 12" ورق تغليف ساندويتشات ديلي مربعات سوداء - 5,000/كرتونة','12" x 12" Papel para envolver sándwiches deli a cuadros negros - 5,000/caja','5,000 / Case'),
('VT-0169','12" x 12" ورق تغليف ساندويتشات ديلي مربعات حمراء - 5,000/كرتونة','12" x 12" Papel para envolver sándwiches deli a cuadros rojos - 5,000/caja','5,000 / Case'),
('VT-0170','6" x 10 3/4" ورق شمعي أبيض متداخل الطي لتغليف ديلي قابل للتخصيص - 6,000/كرتونة','6" x 10 3/4" Papel encerado blanco interplegado personalizable para envolver alimentos deli - 6,000/caja','6,000 / Case'),
('VT-0171','8" x 10 3/4" ورق شمعي أبيض متداخل الطي لتغليف ديلي قابل للتخصيص - 6,000/كرتونة','8" x 10 3/4" Papel encerado blanco interplegado personalizable para envolver alimentos deli - 6,000/caja','6,000 / Case'),
('VT-0172','10" x 10 3/4" ورق شمعي أبيض متداخل الطي لتغليف ديلي قابل للتخصيص - 6,000/كرتونة','10" x 10 3/4" Papel encerado blanco interplegado personalizable para envolver alimentos deli - 6,000/caja','6,000 / Case'),
('VT-0173','12" x 10 3/4" ورق شمعي أبيض متداخل الطي لتغليف ديلي قابل للتخصيص - 6,000/كرتونة','12" x 10 3/4" Papel encerado blanco interplegado personalizable para envolver alimentos deli - 6,000/caja','6,000 / Case'),
('VT-0174','15" x 10 3/4" ورق شمعي أبيض متداخل الطي لتغليف ديلي قابل للتخصيص - 6,000/كرتونة','15" x 10 3/4" Papel encerado blanco interplegado personalizable para envolver alimentos deli - 6,000/caja','6,000 / Case'),
('VT-0175','Specialty Quality Packaging #50 1/2 رطل صينية طعام ورقية بنقشة مربعات حمراء - 1,000/كرتونة','Specialty Quality Packaging #50 1/2 lb Bandeja de comida de papel a cuadros rojos - 1,000/caja','1,000 / Case'),
('VT-0176','Specialty Quality Packaging #100 1 رطل صينية طعام ورقية بنقشة مربعات حمراء - 1,000/كرتونة','Specialty Quality Packaging #100 1 lb Bandeja de comida de papel a cuadros rojos - 1,000/caja','1,000 / Case'),
('VT-0177','Specialty Quality Packaging #200 2 رطل صينية طعام ورقية بنقشة مربعات حمراء - 1,000/كرتونة','Specialty Quality Packaging #200 2 lb Bandeja de comida de papel a cuadros rojos - 1,000/caja','1,000 / Case'),
('VT-0178','Specialty Quality Packaging #300 3 رطل صينية طعام ورقية بنقشة مربعات حمراء - 500/كرتونة','Specialty Quality Packaging #300 3 lb Bandeja de comida de papel a cuadros rojos - 500/caja','500 / Case'),
('VT-0179','Specialty Quality Packaging #500 5 رطل صينية طعام ورقية بنقشة مربعات حمراء - 500/كرتونة','Specialty Quality Packaging #500 5 lb Bandeja de comida de papel a cuadros rojos - 500/caja','500 / Case'),
('VT-0180','[3,000 قطعة] 15" x 17" مناديل عشاء بطبقتين | 1/8 طي | أبيض','[3,000 unidades] 15" x 17" Servilletas de cena de 2 capas | 1/8 Plegado | Blanco','3,000ct'),
('VT-0181','[4,000 قطعة] 9" x 9" مناديل مشروبات بطبقة واحدة | 1/4 طي | أبيض','[4,000 unidades] 9" x 9" Servilletas para bebidas de 1 capa | 1/4 Plegado | Blanco','4,000ct'),
('VT-0182','[4,000 قطعة] 9" x 9" مناديل مشروبات بطبقة واحدة | 1/4 طي | أسود','[4,000 unidades] 9" x 9" Servilletas para bebidas de 1 capa | 1/4 Plegado | Negro','4,000ct'),
('VT-0183','[6,000 قطعة] 6.3" x 8.3" مناديل موزع بطبقتين | طية واحدة | أبيض','[6,000 unidades] 6.3" x 8.3" Servilletas de dispensador de 2 capas | Plegado simple | Blanco','6,000ct'),
('VT-0184','[9,000 قطعة] 7" x 13.4" مناديل بطبقة واحدة | طي طويل | 1/6 طي | أبيض','[9,000 unidades] 7" x 13.4" Servilletas de 1 capa | Plegado alto | 1/6 Plegado | Blanco','9,000ct'),
('VT-0185','[6,000 قطعة] 12" x 12" مناديل غداء بطبقة واحدة | 1/4 طي | أبيض','[6,000 unidades] 12" x 12" Servilletas de almuerzo de 1 capa | 1/4 Plegado | Blanco','6,000ct'),
('VT-0186','[4,000 قطعة] 17" x 17" مناديل عشاء بطبقة واحدة | 1/4 طي | أبيض','[4,000 unidades] 17" x 17" Servilletas de cena de 1 capa | 1/4 Plegado | Blanco','4,000ct'),
('VT-0187','[6,000 قطعة] 8" x 13" مناديل موزع بطبقة واحدة | طية واحدة | كرافت','[6,000 unidades] 8" x 13" Servilletas de dispensador de 1 capa | Plegado simple | Kraft','6,000ct'),
('VT-0188','[4,000 قطعة] 8.8" x 9" مناديل ورقية لليد متعددة الطيات | أبيض','[4,000 unidades] 8.8" x 9" Toallas de mano de papel multiplegadas | Blanco','4,000ct'),
('VT-0189','[6 لفات] 7.8" لفات مناشف ورقية محكمة اللف | أبيض | 800''','[6 rollos] 7.8" Rollos de toallas de papel de bobinado firme | Blanco | 800''','6 Rolls'),
('VT-0190','[6 لفات] 7.8" لفات مناشف ورقية محكمة اللف | بني | 800''','[6 rollos] 7.8" Rollos de toallas de papel de bobinado firme | Marrón | 800''','6 Rolls'),
('VT-0191','بطبقتين 720'' لفة ورق تواليت جامبو عالمية بقطر 9" - 12/كرتونة','de 2 capas 720'' Rollo de papel higiénico jumbo universal de 9" de diámetro - 12/caja','12 / Case')) AS v(sku,ar,es,pack) WHERE p.sku=v.sku;
-- Public catalog never exposes exact stock, supplier data, warehouse location, or customer data.
CREATE OR REPLACE FUNCTION public.velvet16_catalog() RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog,public AS $$
 SELECT coalesce(jsonb_agg(jsonb_build_object('sku',p.sku,'name_en',p.name_en,'name_ar',p.name_ar,'name_es',p.name_es,
 'category',p.category,'pack',p.pack,'available',CASE WHEN p.stock IS NULL THEN NULL ELSE p.stock>0 END,
 'url',CASE WHEN ph.verified THEN ph.url ELSE NULL END) ORDER BY p.sku),'[]'::jsonb)
 FROM public.velvet13_products p LEFT JOIN public.product_photos ph ON ph.sku=p.sku WHERE p.active
$$;
CREATE OR REPLACE FUNCTION public.velvet13_availability() RETURNS table(sku text,available boolean)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog,public AS $$
 SELECT p.sku,CASE WHEN p.stock IS NULL THEN NULL ELSE p.stock>0 END FROM public.velvet13_products p WHERE p.active
$$;

CREATE OR REPLACE FUNCTION public.velvet16_snapshot() RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=pg_catalog,public AS $$
DECLARE result jsonb;
BEGIN
 IF NOT public.velvet16_is_owner() THEN RAISE EXCEPTION 'Forbidden'; END IF;
 SELECT jsonb_build_object(
  'products',coalesce((SELECT jsonb_agg(to_jsonb(p)||jsonb_build_object('url',ph.url,'license',ph.license,'verified',ph.verified) ORDER BY p.sku)
   FROM public.velvet13_products p LEFT JOIN public.product_photos ph ON ph.sku=p.sku),'[]'::jsonb),
  'suppliers',coalesce((SELECT jsonb_agg(to_jsonb(s) ORDER BY s.name,s.id) FROM public.velvet16_suppliers s),'[]'::jsonb),
  'customers',coalesce((SELECT jsonb_agg(jsonb_build_object(
   'id',u.id,'email',u.email,'confirmed',u.email_confirmed_at IS NOT NULL,'created_at',u.created_at,
   'name',coalesce(c.name,o.customer->>'name',''),'company',coalesce(c.company,o.customer->>'company',''),
   'phone',coalesce(c.phone,o.customer->>'phone',''),'address',coalesce(c.address,o.customer->>'address',''),
   'notes',coalesce(c.notes,''),'order_count',(SELECT count(*) FROM public.orders ord WHERE ord.customer_id=u.id),
   'last_order',o.created_at) ORDER BY u.created_at DESC,u.id)
   FROM auth.users u LEFT JOIN public.velvet16_customer_profiles c ON c.id=u.id
   LEFT JOIN LATERAL (SELECT customer,created_at FROM public.orders WHERE customer_id=u.id ORDER BY created_at DESC,id DESC LIMIT 1) o ON true
   WHERE NOT EXISTS(SELECT 1 FROM public.owners own WHERE own.id=u.id)),'[]'::jsonb),
  'movements',coalesce((SELECT jsonb_agg(to_jsonb(m) ORDER BY m.id DESC) FROM
   (SELECT id,sku,before_qty,after_qty,reason,order_id,created_at FROM public.velvet16_stock_log ORDER BY id DESC LIMIT 200) m),'[]'::jsonb),
  'pending',(SELECT count(*) FROM public.orders WHERE status='Pending'),
  'order_count',(SELECT count(*) FROM public.orders)
 ) INTO result;
 RETURN result;
END $$;

-- SKU and category are validated, stock is changed ONLY by the separate stock transaction.
CREATE OR REPLACE FUNCTION public.velvet16_save_item(p_item jsonb,p_create boolean) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
DECLARE s text:=p_item->>'sku'; cat text:=p_item->>'category'; sup uuid; ph text:=nullif(btrim(p_item->>'url'),'');
 lvl integer; loc text; existing public.velvet13_products%ROWTYPE;
BEGIN
 IF NOT public.velvet16_is_owner() THEN RAISE EXCEPTION 'Forbidden'; END IF;
 IF jsonb_typeof(p_item) IS DISTINCT FROM 'object' OR octet_length(p_item::text)>16000 OR p_create IS NULL THEN RAISE EXCEPTION 'Invalid item'; END IF;
 IF coalesce(s,'') !~ '^VT-[0-9]{4,6}$' THEN RAISE EXCEPTION 'Invalid SKU'; END IF;
 IF cat IS NULL OR NOT EXISTS(SELECT 1 FROM public.velvet13_products WHERE category=cat) THEN RAISE EXCEPTION 'Invalid category'; END IF;
 IF EXISTS(SELECT 1 FROM unnest(ARRAY['name_en','name_ar','name_es']) k WHERE coalesce(length(btrim(p_item->>k)),0) NOT BETWEEN 1 AND 500) THEN RAISE EXCEPTION 'Three translations required'; END IF;
 lvl:=(p_item->>'reorder_level')::integer; loc:=coalesce(p_item->>'location','');
 IF lvl IS NULL OR lvl NOT BETWEEN 0 AND 100000000 OR length(loc)>300 OR length(coalesce(p_item->>'pack',''))>80 THEN RAISE EXCEPTION 'Invalid item details'; END IF;
 sup:=nullif(p_item->>'supplier_id','')::uuid;
 IF NOT p_create THEN
  SELECT * INTO existing FROM public.velvet13_products WHERE sku=s FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Unknown SKU'; END IF;
 END IF;
 IF sup IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.velvet16_suppliers WHERE id=sup AND (active OR (NOT p_create AND existing.supplier_id=sup))) THEN RAISE EXCEPTION 'Unavailable supplier'; END IF;
 IF ph IS NOT NULL AND (ph !~ '^https://[^[:space:]]+$' OR length(ph)>2048 OR coalesce(length(btrim(p_item->>'license')),0) NOT BETWEEN 1 AND 1000 OR p_item->>'verified' IS DISTINCT FROM 'true') THEN RAISE EXCEPTION 'Photo permission and match required'; END IF;
 IF p_create THEN
  INSERT INTO public.velvet13_products(sku,category,name_en,name_ar,name_es,pack,reorder_level,location,supplier_id)
   VALUES(s,cat,btrim(p_item->>'name_en'),btrim(p_item->>'name_ar'),btrim(p_item->>'name_es'),coalesce(p_item->>'pack',''),lvl,loc,sup);
 ELSE
  UPDATE public.velvet13_products SET category=cat,name_en=btrim(p_item->>'name_en'),name_ar=btrim(p_item->>'name_ar'),name_es=btrim(p_item->>'name_es'),pack=coalesce(p_item->>'pack',''),reorder_level=lvl,location=loc,supplier_id=sup WHERE sku=s;
 END IF;
 IF ph IS NULL THEN DELETE FROM public.product_photos WHERE sku=s;
 ELSE INSERT INTO public.product_photos(sku,url,license,verified) VALUES(s,ph,btrim(p_item->>'license'),true)
 ON CONFLICT(sku) DO UPDATE SET url=excluded.url,license=excluded.license,verified=true; END IF;
END $$;

CREATE OR REPLACE FUNCTION public.velvet16_item_active(p_sku text,p_active boolean) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
BEGIN
 IF NOT public.velvet16_is_owner() THEN RAISE EXCEPTION 'Forbidden'; END IF;
 IF p_active IS NULL THEN RAISE EXCEPTION 'Invalid state'; END IF;
 UPDATE public.velvet13_products SET active=p_active WHERE sku=p_sku;
 IF NOT FOUND THEN RAISE EXCEPTION 'Unknown SKU'; END IF;
END $$;

CREATE OR REPLACE FUNCTION public.velvet16_save_supplier(p_id uuid,p_data jsonb) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
DECLARE result uuid:=p_id;
BEGIN
 IF NOT public.velvet16_is_owner() THEN RAISE EXCEPTION 'Forbidden'; END IF;
 IF jsonb_typeof(p_data) IS DISTINCT FROM 'object' OR octet_length(p_data::text)>12000 OR coalesce(length(btrim(p_data->>'name')),0) NOT BETWEEN 1 AND 300 THEN RAISE EXCEPTION 'Invalid supplier'; END IF;
 IF p_id IS NULL THEN
  INSERT INTO public.velvet16_suppliers(name,contact,email,phone,address,notes)
  VALUES(btrim(p_data->>'name'),left(coalesce(p_data->>'contact',''),300),left(coalesce(p_data->>'email',''),300),left(coalesce(p_data->>'phone',''),100),left(coalesce(p_data->>'address',''),1000),left(coalesce(p_data->>'notes',''),1000)) RETURNING id INTO result;
 ELSE
  UPDATE public.velvet16_suppliers SET name=btrim(p_data->>'name'),contact=left(coalesce(p_data->>'contact',''),300),email=left(coalesce(p_data->>'email',''),300),phone=left(coalesce(p_data->>'phone',''),100),address=left(coalesce(p_data->>'address',''),1000),notes=left(coalesce(p_data->>'notes',''),1000),updated_at=now() WHERE id=p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Unknown supplier'; END IF;
 END IF;
 RETURN result;
END $$;
CREATE OR REPLACE FUNCTION public.velvet16_supplier_active(p_id uuid,p_active boolean) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
BEGIN
 IF NOT public.velvet16_is_owner() THEN RAISE EXCEPTION 'Forbidden'; END IF;
 IF p_active IS NULL THEN RAISE EXCEPTION 'Invalid state'; END IF;
 UPDATE public.velvet16_suppliers SET active=p_active,updated_at=now() WHERE id=p_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Unknown supplier'; END IF;
END $$;
CREATE OR REPLACE FUNCTION public.velvet16_save_customer(p_id uuid,p_data jsonb) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
BEGIN
 IF NOT public.velvet16_is_owner() THEN RAISE EXCEPTION 'Forbidden'; END IF;
 IF jsonb_typeof(p_data) IS DISTINCT FROM 'object' OR octet_length(p_data::text)>12000 OR NOT EXISTS(SELECT 1 FROM auth.users WHERE id=p_id) OR EXISTS(SELECT 1 FROM public.owners WHERE id=p_id) THEN RAISE EXCEPTION 'Invalid customer'; END IF;
 INSERT INTO public.velvet16_customer_profiles(id,name,company,phone,address,notes)
 VALUES(p_id,left(coalesce(p_data->>'name',''),300),left(coalesce(p_data->>'company',''),300),left(coalesce(p_data->>'phone',''),100),left(coalesce(p_data->>'address',''),1000),left(coalesce(p_data->>'notes',''),1000))
 ON CONFLICT(id) DO UPDATE SET name=excluded.name,company=excluded.company,phone=excluded.phone,address=excluded.address,notes=excluded.notes,updated_at=now();
END $$;

-- Every count change, including order confirmation/cancellation, leaves a history row.
CREATE OR REPLACE FUNCTION public.velvet16_log_stock() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
BEGIN
 IF OLD.stock IS DISTINCT FROM NEW.stock THEN
  INSERT INTO public.velvet16_stock_log(sku,before_qty,after_qty,reason,order_id,actor_id)
  VALUES(NEW.sku,OLD.stock,NEW.stock,coalesce(nullif(current_setting('velvet16.stock_reason',true),''),'Stock update'),
    nullif(current_setting('velvet16.order_id',true),'')::uuid,auth.uid());
 END IF;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS velvet16_stock_audit ON public.velvet13_products;
CREATE TRIGGER velvet16_stock_audit AFTER UPDATE OF stock ON public.velvet13_products
FOR EACH ROW EXECUTE FUNCTION public.velvet16_log_stock();
CREATE OR REPLACE FUNCTION public.velvet16_adjust_stock(p_sku text,p_mode text,p_qty integer,p_expected integer,p_reason text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
DECLARE old_qty integer; new_qty bigint;
BEGIN
 IF NOT public.velvet16_is_owner() THEN RAISE EXCEPTION 'Forbidden'; END IF;
 IF p_mode IS NULL OR p_mode NOT IN ('count','receive','issue') OR p_qty IS NULL OR p_qty NOT BETWEEN 0 AND 100000000
 OR (p_mode<>'count' AND p_qty=0) OR coalesce(length(btrim(p_reason)),0) NOT BETWEEN 1 AND 500 THEN RAISE EXCEPTION 'Invalid adjustment'; END IF;
 SELECT stock INTO old_qty FROM public.velvet13_products WHERE sku=p_sku FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Unknown SKU'; END IF;
 IF old_qty IS DISTINCT FROM p_expected THEN RAISE EXCEPTION 'Stock changed; refresh first'; END IF;
 IF old_qty IS NULL AND p_mode<>'count' THEN RAISE EXCEPTION 'Enter initial count first'; END IF;
 new_qty:=CASE p_mode WHEN 'count' THEN p_qty WHEN 'receive' THEN old_qty::bigint+p_qty ELSE old_qty::bigint-p_qty END;
 IF new_qty NOT BETWEEN 0 AND 100000000 THEN RAISE EXCEPTION 'Invalid resulting stock'; END IF;
 PERFORM set_config('velvet16.stock_reason',p_mode||': '||btrim(p_reason),true);
 PERFORM set_config('velvet16.order_id','',true);
 UPDATE public.velvet13_products SET stock=new_qty::integer WHERE sku=p_sku;
END $$;
create or replace function public.velvet13_submit_order(p_customer jsonb,p_items jsonb) returns uuid
language plpgsql security definer set search_path=pg_catalog,public as $$
declare uid uuid:=auth.uid(); id_out uuid; row_item jsonb; sku_in text; qty_in integer; seen text[]:='{}'; clean_items jsonb:='[]'; clean_customer jsonb; product_name text; customer_email text;
begin
 if uid is null then raise exception 'Authentication required'; end if;
 select email into customer_email from auth.users where id=uid and email_confirmed_at is not null;
 if customer_email is null then raise exception 'Confirmed email required'; end if;
 if jsonb_typeof(p_customer) is distinct from 'object' or octet_length(p_customer::text)>12000 then raise exception 'Invalid customer'; end if;
 if nullif(btrim(p_customer->>'name'),'') is null or nullif(btrim(p_customer->>'company'),'') is null or nullif(btrim(p_customer->>'address'),'') is null then raise exception 'Missing customer details'; end if;
 clean_customer:=jsonb_build_object('name',left(p_customer->>'name',300),'company',left(p_customer->>'company',300),'email',customer_email,'phone',left(coalesce(p_customer->>'phone',''),300),'address',left(p_customer->>'address',1000),'notes',left(coalesce(p_customer->>'notes',''),1000));
 if jsonb_typeof(p_items) is distinct from 'array' then raise exception 'Invalid order items'; end if;
 if jsonb_array_length(p_items) not between 1 and 500 or octet_length(p_items::text)>40000 then raise exception 'Invalid item count'; end if;
 -- Prevent accidental/malicious oversized submission bursts (serializes requests by user).
 perform pg_advisory_xact_lock(hashtextextended(uid::text,13));
 if (select count(*) from public.orders where customer_id=uid and created_at>now()-interval '1 minute')>=5 then raise exception 'Too many orders'; end if;
 for row_item in select value from jsonb_array_elements(p_items) order by value->>'sku' loop
  sku_in:=row_item->>'sku';
  if sku_in is null or sku_in=any(seen) or coalesce(row_item->>'qty','') !~ '^[1-9][0-9]{0,3}$' then raise exception 'Invalid SKU or quantity'; end if;
  qty_in:=(row_item->>'qty')::integer;
  select name_en into product_name from public.velvet13_products where sku=sku_in and active FOR SHARE;
  if not found then raise exception 'Unknown SKU'; end if;
  seen:=array_append(seen,sku_in);clean_items:=clean_items||jsonb_build_array(jsonb_build_object('sku',sku_in,'qty',qty_in,'name',product_name));
 end loop;
 insert into public.orders(customer_id,customer,items,status) values(uid,clean_customer,clean_items,'Pending') returning id into id_out;
 insert into public.velvet13_mail_queue(order_id) values(id_out);
 return id_out;
end $$;
create or replace function public.velvet13_set_status(p_id uuid,p_status text) returns void
language plpgsql security definer set search_path=pg_catalog,public as $$
declare old_status text; order_items jsonb; i jsonb; s text; n int; available int; r record;
begin
 if not public.velvet16_is_owner() then raise exception 'Forbidden'; end if;
 select status,items into old_status,order_items from public.orders where id=p_id for update;
 if not found then raise exception 'Unknown order'; end if;
 if old_status=p_status then return; end if;
 if not ((old_status='Pending' and p_status in ('Confirmed','Cancelled')) or (old_status='Confirmed' and p_status in ('Processing','Cancelled')) or (old_status='Processing' and p_status in ('Shipped','Cancelled')) or (old_status='Shipped' and p_status='Delivered')) then raise exception 'Invalid transition'; end if;
 perform set_config('velvet16.stock_reason','Order '||p_status,true);
 perform set_config('velvet16.order_id',p_id::text,true);
 if old_status='Pending' and p_status='Confirmed' then
  -- Deterministic SKU locks avoid overselling and deadlocks.
  for i in select value from jsonb_array_elements(order_items) order by value->>'sku' loop
   s:=i->>'sku';n:=coalesce(i->>'qty',i->>'quantity')::int;
   if n is null or n<1 or n>9999 then raise exception 'Invalid legacy order'; end if;
   select stock into available from public.velvet13_products where sku=s for update;
   if not found then raise exception 'Unknown SKU'; end if;
   if available is not null then
    if available<n then raise exception 'Insufficient confirmed stock'; end if;
    update public.velvet13_products set stock=stock-n where sku=s;
    insert into public.velvet13_reservations(order_id,sku,qty) values(p_id,s,n);
   end if;
  end loop;
 elsif p_status='Cancelled' then
  for r in select * from public.velvet13_reservations where order_id=p_id order by sku loop
   update public.velvet13_products set stock=stock+r.qty where sku=r.sku and stock is not null;
  end loop;
  delete from public.velvet13_reservations where order_id=p_id;
 end if;
 update public.orders set status=p_status where id=p_id;
end $$;
CREATE OR REPLACE FUNCTION public.velvet14_mail_state(p_order_id uuid)
RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp
AS $$
 SELECT CASE
   WHEN q.sent_at IS NOT NULL THEN 'accepted'
   WHEN q.attempts >= 5 THEN 'action_required'
   ELSE 'queued'
 END
 FROM public.velvet13_mail_queue q
 JOIN public.orders o ON o.id=q.order_id
 WHERE q.order_id=p_order_id AND auth.uid() IS NOT NULL AND
  (o.customer_id=auth.uid() OR public.velvet16_is_owner());
$$;
REVOKE ALL ON FUNCTION public.velvet16_catalog() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.velvet13_availability() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.velvet16_snapshot() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.velvet16_save_item(jsonb,boolean) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.velvet16_item_active(text,boolean) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.velvet16_save_supplier(uuid,jsonb) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.velvet16_supplier_active(uuid,boolean) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.velvet16_save_customer(uuid,jsonb) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.velvet16_log_stock() FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.velvet16_adjust_stock(text,text,integer,integer,text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.velvet13_submit_order(jsonb,jsonb) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.velvet13_set_status(uuid,text) FROM PUBLIC,anon,authenticated;
REVOKE ALL ON FUNCTION public.velvet14_mail_state(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.velvet16_catalog() TO anon,authenticated;
GRANT EXECUTE ON FUNCTION public.velvet13_availability() TO anon,authenticated;
GRANT EXECUTE ON FUNCTION public.velvet16_snapshot() TO authenticated;
GRANT EXECUTE ON FUNCTION public.velvet16_save_item(jsonb,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.velvet16_item_active(text,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.velvet16_save_supplier(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.velvet16_supplier_active(uuid,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION public.velvet16_save_customer(uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.velvet16_adjust_stock(text,text,integer,integer,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.velvet13_submit_order(jsonb,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.velvet13_set_status(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.velvet14_mail_state(uuid) TO authenticated;
COMMIT;
