-- Velvet USA Trading V14.1: fresh Supabase project setup.
-- Run in SQL Editor of a new project only. Existing projects: back up and review migrations.
-- No secrets or manager assignment included.

-- V13 migration, deliberately preserves existing V12 orders and owners.
-- Test in a staging Supabase project first; back up production before migration.
begin;
create table if not exists public.owners(id uuid primary key references auth.users(id));
create table if not exists public.orders(id uuid primary key default gen_random_uuid(), customer_id uuid not null references auth.users(id), created_at timestamptz not null default now(), customer jsonb not null, items jsonb not null check(jsonb_typeof(items)='array' and jsonb_array_length(items)>0), status text not null default 'Pending' check(status in ('Pending','Confirmed','Processing','Shipped','Delivered','Cancelled')));
create table if not exists public.product_photos(sku text primary key,url text not null check(url like 'https://%'));
alter table public.product_photos add column if not exists license text;
alter table public.product_photos add column if not exists verified boolean not null default false;
create table if not exists public.velvet13_products(sku text primary key, name_en text not null, category text not null, stock integer check(stock>=0));
create table if not exists public.velvet13_reservations(order_id uuid references public.orders(id), sku text references public.velvet13_products(sku), qty integer not null check(qty>0), primary key(order_id,sku));
create table if not exists public.velvet13_mail_queue(order_id uuid primary key references public.orders(id), created_at timestamptz not null default now(), attempts int not null default 0, locked_until timestamptz, sent_at timestamptz, last_error text);
alter table public.owners enable row level security;
alter table public.orders enable row level security;
alter table public.product_photos enable row level security;
alter table public.velvet13_products enable row level security;
alter table public.velvet13_reservations enable row level security;
alter table public.velvet13_mail_queue enable row level security;
create index if not exists velvet13_order_customer on public.orders(customer_id,created_at desc);
revoke all on public.owners,public.orders,public.product_photos,public.velvet13_products,public.velvet13_reservations,public.velvet13_mail_queue from anon,authenticated;
grant select on public.owners,public.orders to authenticated;
grant select on public.product_photos to anon,authenticated;
grant select on public.velvet13_products to authenticated;
drop policy if exists owner_self on public.owners;
create policy owner_self on public.owners for select to authenticated using(id=auth.uid());
drop policy if exists read_orders on public.orders;
create policy read_orders on public.orders for select to authenticated using(customer_id=auth.uid() or exists(select 1 from public.owners where id=auth.uid()));
drop policy if exists create_orders on public.orders;
drop policy if exists owner_update on public.orders;
drop policy if exists photo_read on public.product_photos;
drop policy if exists photo_owner on public.product_photos;
drop policy if exists velvet13_photo_anon on public.product_photos;
create policy velvet13_photo_anon on public.product_photos for select to anon using(verified=true);
create policy photo_read on public.product_photos for select to authenticated using(verified=true or exists(select 1 from public.owners where id=auth.uid()));
drop policy if exists velvet13_catalog_read on public.velvet13_products;
create policy velvet13_catalog_read on public.velvet13_products for select to authenticated using(exists(select 1 from public.owners where id=auth.uid()));
insert into public.velvet13_products(sku,name_en,category) values
('VT-0001','[1,000 Ct] PP Plastic Heavy Weight Forks Unwrapped | Black','Disposable Utensils'),
('VT-0002','[1,000 Ct] PP Plastic Heavy Weight Forks Unwrapped | White','Disposable Utensils'),
('VT-0003','[1,000 Ct] PP Plastic Heavy Weight Forks Wrapped | Black','Disposable Utensils'),
('VT-0004','[1,000 Ct] PP Plastic Heavy Weight Forks Wrapped | White','Disposable Utensils'),
('VT-0005','[1,000 Ct] PP Plastic Medium Weight Forks Unwrapped | White','Disposable Utensils'),
('VT-0006','[1,000 Ct] PP Plastic Heavy Weight Knives Unwrapped | Black','Disposable Utensils'),
('VT-0007','[1,000 Ct] PP Plastic Heavy Weight Knives Unwrapped | White','Disposable Utensils'),
('VT-0008','[1,000 Ct] PP Plastic Heavy Weight Knives Wrapped | Black','Disposable Utensils'),
('VT-0009','[1,000 Ct] PP Plastic Heavy Weight Knives Wrapped | White','Disposable Utensils'),
('VT-0010','[1,000 Ct] PP Plastic Medium Weight Knives Unwrapped | White','Disposable Utensils'),
('VT-0011','[1,000 Ct] PP Plastic Heavy Weight Tea Spoons Unwrapped | Black','Disposable Utensils'),
('VT-0012','[1,000 Ct] PP Plastic Heavy Weight Tea Spoons Unwrapped | White','Disposable Utensils'),
('VT-0013','[1,000 Ct] PP Plastic Heavy Weight Tea Spoons Wrapped | Black','Disposable Utensils'),
('VT-0014','[1,000 Ct] PP Plastic Heavy Weight Tea Spoons Wrapped | White','Disposable Utensils'),
('VT-0015','[1,000 Ct] PP Plastic Medium Weight Tea Spoons Unwrapped | White','Disposable Utensils'),
('VT-0016','[1,000 Ct] PP Plastic Heavy Weight Soup Spoons Unwrapped | White','Disposable Utensils'),
('VT-0017','[1,000 Ct] PP Plastic Heavy Weight Soup Spoons Unwrapped | Black','Disposable Utensils'),
('VT-0018','[500 Ct] PP Plastic Medium Weight Cutlery Kits with Salt and Pepper | White','Disposable Utensils'),
('VT-0019','[250 Ct] PP Plastic Medium Weight Cutlery Kits with Salt and Pepper | White','Disposable Utensils'),
('VT-0020','[250 Ct] PP Plastic Heavy Weight Cutlery Kits with Salt and Pepper | Black','Disposable Utensils'),
('VT-0021','[100 Ct] 17.5" × 15.5" Pre-Rolled Linen-Feel Napkin and Extra Heavy Weight PS Plastic Cutlery Kits | Black','Disposable Utensils'),
('VT-0022','[150ct] 9" x 6" Microwaveable Mineral Filled PP Hinged Containers | Black','Hinged Food Containers MFPP'),
('VT-0023','[150ct] 8" x 8" Microwaveable Mineral-Filled PP Hinged Food Containers | 3-Compartment | Black','Hinged Food Containers MFPP'),
('VT-0024','[150ct] 8" x 8" Microwaveable Mineral-Filled PP Hinged Food Containers | 1-Compartment | Black','Hinged Food Containers MFPP'),
('VT-0025','[150ct] 9" x 9" Microwaveable Mineral-Filled PP Hinged Food Containers | 3-Compartment | Black','Hinged Food Containers MFPP'),
('VT-0026','[150ct] 9" x 9" Microwaveable Mineral-Filled PP Hinged Food Containers | 1-Compartment | Black','Hinged Food Containers MFPP'),
('VT-0027','[250ct] 6" x 6" Microwaveable Mineral Filled PP Hinged Containers | Black','Hinged Food Containers MFPP'),
('VT-0028','[150ct] 9" x 6" Microwaveable Mineral Filled PP Hinged Containers | White','Hinged Food Containers MFPP'),
('VT-0029','[150ct] 8" x 8" Microwaveable Mineral-Filled PP Hinged Food Containers | 3-Compartment | White','Hinged Food Containers MFPP'),
('VT-0030','[150ct] 8" x 8" Microwaveable Mineral-Filled PP Hinged Food Containers | 1-Compartment | White','Hinged Food Containers MFPP'),
('VT-0031','[150ct] 9" x 9" Microwaveable Mineral-Filled PP Hinged Food Containers | 3-Compartment | White','Hinged Food Containers MFPP'),
('VT-0032','[150ct] 9" x 9" Microwaveable Mineral-Filled PP Hinged Food Containers | 1-Compartment | White','Hinged Food Containers MFPP'),
('VT-0033','[250ct] 6" x 6" Microwaveable Mineral Filled PP Hinged Containers | White','Hinged Food Containers MFPP'),
('VT-0034','[150ct] 9" x 9" x 3" Premium PP Hinged Food Containers | 3-Compartment | Black and Clear Lid','Hinged Food Containers MFPP'),
('VT-0035','[150ct] 9" x 9" x 3" Premium PP Hinged Food Containers | 1-Compartment | Black and Clear Lid','Hinged Food Containers MFPP'),
('VT-0036','[150ct] 8" x 8" x 3" Premium PP Hinged Food Containers | 3-Compartment | Black and Clear Lid','Hinged Food Containers MFPP'),
('VT-0037','[150ct] 8" x 8" x 3" Premium PP Hinged Food Containers | 1-Compartment | Black and Clear Lid','Hinged Food Containers MFPP'),
('VT-0038','[240ct] 6" x 6" PS Plastic Hinged Food Containers | Clear','Hinged Food Containers MFPP'),
('VT-0039','[240ct] 5" x 5.5" PS Plastic Hinged Food Containers | Clear','Hinged Food Containers MFPP'),
('VT-0040','Dart 205HT1 9" x 6" x 3" Foam Take-Out Container with Perforated Hinged Lid - 200/Case White','Hinged Food Container Foam'),
('VT-0041','Dart 90HT3R 9" x 9" x 3" Foam Square Take-Out Container with Perforated Hinged Lid - 200/Case 3 Compartment White','Hinged Food Container Foam'),
('VT-0042','Dart 90HT1R 9" x 9" x 3" Foam Square Take-Out Container with Perforated Hinged Lid - 200/Case 1 Compartment White','Hinged Food Container Foam'),
('VT-0043','Dart 85HT1R 8" x 8" x 3" Foam Square Take-Out Container with Perforated Hinged Lid - 200/Case 1 Compartment White','Hinged Food Container Foam'),
('VT-0044','Dart 85HT3R 8" x 8" x 3" Foam Square Take-Out Container with Perforated Hinged Lid - 200/Case 3 Compartment White','Hinged Food Container Foam'),
('VT-0045','Dart 60HT1 6" x 6" x 3" White Foam Hinged Lid Container - 500/Case','Hinged Food Container Foam'),
('VT-0046','Dart 90HT3R 9" x 9" x 3" Foam Square Take-Out Container with Perforated Hinged Lid - 200/Case 3 Compartment Black','Hinged Food Container Foam'),
('VT-0047','Dart 90HT1R 9" x 9" x 3" Foam Square Take-Out Container with Perforated Hinged Lid - 200/Case 1 Compartment Black','Hinged Food Container Foam'),
('VT-0048','Dart 85HT1R 8" x 8" x 3" Foam Square Take-Out Container with Perforated Hinged Lid - 200/Case 1 Compartment Black','Hinged Food Container Foam'),
('VT-0049','Dart 85HT3R 8" x 8" x 3" Foam Square Take-Out Container with Perforated Hinged Lid - 200/Case 3 Compartment Black','Hinged Food Container Foam'),
('VT-0050','Dart 60HT1 6" x 6" x 3" Black Foam Hinged Lid Container - 500/Case','Hinged Food Container Foam'),
('VT-0051','Dart 50HT1 5" x 5" x 3" White Foam Hinged Lid Container - 500/Case','Hinged Food Container Foam'),
('VT-0052','[400ct] 10" Mineral Filled PP Plates | 3-compartment | Round | White','Plates'),
('VT-0053','[400ct] 10" Mineral Filled PP Plates | 1-compartment | Round | White','Plates'),
('VT-0054','[400ct] 9" Mineral Filled PP Plates | 3-compartment | Round | White','Plates'),
('VT-0055','[400ct] 9" Mineral Filled PP Plates | 1-compartment | Round | White','Plates'),
('VT-0056','[1000ct] 6" Compostable Bagasse Plates | Round | Natural','Plates'),
('VT-0057','[500ct] 12.5" x 10" Compostable Bagasse Plates | Oval | Natural','Plates'),
('VT-0058','[500ct] 8.5" x 10" Compostable Bagasse Plates | Oval | Natural','Plates'),
('VT-0059','[150ct] 16oz PET Salad Bowl with Lid | Clear','Salad Bowl'),
('VT-0060','[150ct] 24oz PET Salad Bowl with Lid | Clear','Salad Bowl'),
('VT-0061','[150ct] 32oz PET Salad Bowl with Lid | Clear','Salad Bowl'),
('VT-0062','[150ct] 16 oz PP Plastic Microwaveable Takeout Containers & Lids | Round | Black','Round Takeout Containers'),
('VT-0063','[150ct] 24 oz PP Plastic Microwaveable Takeout Containers & Lids | Round | Black','Round Takeout Containers'),
('VT-0064','[150ct] 32 oz PP Plastic Microwaveable Takeout Containers & Lids | Round | Black','Round Takeout Containers'),
('VT-0065','[150ct] 48 oz PP Plastic Microwaveable Takeout Containers & Lids | Round | Black','Round Takeout Containers'),
('VT-0066','[1,000 ct] 9 oz PET Cold Cups | 92mm | Clear','Plastic Cups & Lids'),
('VT-0067','[1,000 ct] 12 oz PET Cold Cups | 98mm | Clear','Plastic Cups & Lids'),
('VT-0068','[1,000 ct] 16 oz PET Cold Cups | 98mm | Clear','Plastic Cups & Lids'),
('VT-0069','[600 ct] 20 oz PET Cold Cups | 98mm | Clear','Plastic Cups & Lids'),
('VT-0070','[600 ct] 24 oz PET Cold Cups | 98mm | Clear','Plastic Cups & Lids'),
('VT-0071','[300 ct] 32 oz PET Cold Cups | 107mm | Clear','Plastic Cups & Lids'),
('VT-0072','[500 ct] 24oz Tall Premium PP Cups | 90 mm | White frosted','Plastic Cups & Lids'),
('VT-0073','[1,000 ct] 98mm PET Flat Lids | Clear | For 12-24 oz PET Cups','Plastic Cups & Lids'),
('VT-0074','[1,000 ct] 98mm PET Dome Lids with 1" Hole | Clear | For 12-24 oz PET Cups','Plastic Cups & Lids'),
('VT-0075','[1,000 ct] 90mm PP Plastic Sipper Dome Lids | White | For Tall Premium PP Cups','Plastic Cups & Lids'),
('VT-0076','8 oz. Tall White Poly Paper Hot Cup - 1,000/Case','Hot Paper Cups, Sleeves and Lids'),
('VT-0077','12 oz. White Poly Paper Hot Cup - 1,000/Case','Hot Paper Cups, Sleeves and Lids'),
('VT-0078','16 oz. White Poly Paper Hot Cup - 1,000/Case','Hot Paper Cups, Sleeves and Lids'),
('VT-0079','20 oz. White Poly Paper Hot Cup - 600/Case','Hot Paper Cups, Sleeves and Lids'),
('VT-0080','24 oz. Single Wall White Poly Paper Hot Cup - 500/Case','Hot Paper Cups, Sleeves and Lids'),
('VT-0081','White Hot Paper Cup Travel Lid for 10-24 oz. Standard Cups and 8 oz. Squat Cups - 1,000/Case','Hot Paper Cups, Sleeves and Lids'),
('VT-0082','Black Hot Paper Cup Travel Lid for 10-24 oz. Standard Cups and 8 oz. Squat Cups - 1,000/Case','Hot Paper Cups, Sleeves and Lids'),
('VT-0083','10-20 oz. Kraft Coffee Cup Sleeve - 1,200/Case','Hot Paper Cups, Sleeves and Lids'),
('VT-0084','4-Cup Molded Fiber Drink Carrier - 300/Case','Cup Carrier'),
('VT-0085','Dart 12 oz. White Customizable Foam Cup - 1,000/Case','Foam Cups'),
('VT-0086','Dart 16 oz. White Customizable Foam Cup - 1,000/Case','Foam Cups'),
('VT-0087','Dart 20 oz. White Customizable Foam Cup - 500/Case','Foam Cups'),
('VT-0088','Dart 24 oz. White Customizable Foam Cup - 500/Case','Foam Cups'),
('VT-0089','Dart 32 oz. White Customizable Foam Travel Cup - 400/Case','Foam Cups'),
('VT-0090','[1,2000ct] 7.8" Paper Wrapped Jumbo Straws | Clear','Straws'),
('VT-0091','[2,000ct] 10.25" Giant Paper Wrapped Straw | Black','Straws'),
('VT-0092','9" Neon Extra Wide Pointed Wrapped Boba Straw - 1,600/Case','Straws'),
('VT-0093','Dart 6SJ12 6 oz. White Customizable Foam Food Container - 1,000/Case','Foam Bowls'),
('VT-0094','Dart 4J6 4 oz. White Customizable Foam Food Container - 1,000/Case','Foam Bowls'),
('VT-0095','Dart 8SJ12 8 oz. Squat White Customizable Foam Food Container - 1,000/Case','Foam Bowls'),
('VT-0096','Dart 12SJ20 12 oz. White Customizable Foam Food Container - 500/Case','Foam Bowls'),
('VT-0097','Dart 3.5, 4, and 6 oz. White Vented Lid - 1,000/Case','Foam Bowls'),
('VT-0098','Dart 6, 8, 12, and 14 oz. White Vented Lid - 1,000/Case','Foam Bowls'),
('VT-0099','[1,000ct] Powder-Free Nitrile Gloves | Small | Black','Gloves'),
('VT-0100','[1,000ct] Powder-Free Nitrile Gloves | Medium | Black','Gloves'),
('VT-0101','[1,000ct] Powder-Free Nitrile Gloves | Large | Black','Gloves'),
('VT-0102','[1,000ct] Powder-Free Nitrile Gloves | X-Large | Black','Gloves'),
('VT-0103','[1,000ct] Powder-Free Vinyl Gloves | Small | Clear','Gloves'),
('VT-0104','[1,000ct] Powder-Free Vinyl Gloves | Medium | Clear','Gloves'),
('VT-0105','[1,000ct] Powder-Free Vinyl Gloves | Large | Clear','Gloves'),
('VT-0106','[1,000ct] Powder-Free Vinyl Gloves | X-Large | Clear','Gloves'),
('VT-0107','1.8 Mil Thick Disposable Foodservice TPE Gloves - Large - 5,000/Case','Gloves'),
('VT-0108','Disposable 1 Mil Thick Poly Gloves - Large for Food Service - 5000/case','Gloves'),
('VT-0109','Foodservice Film with Serrated Cutter 12" x 2000''','Stretch Wrap'),
('VT-0110','Foodservice Film with Serrated Cutter 18" x 2000''','Stretch Wrap'),
('VT-0111','Foodservice Film with Serrated Cutter 24" x 2000''','Stretch Wrap'),
('VT-0112','[1ct] 18" x 1000'' Aluminum Foil Roll Heavy Duty','Aluminum Foil Products'),
('VT-0113','[1ct] 18" x 500'' Aluminum Foil Roll Heavy Duty','Aluminum Foil Products'),
('VT-0114','[1ct] 18" x 500'' Aluminum Foil Roll Extra Heavy Duty','Aluminum Foil Products'),
('VT-0115','[1ct] 12" x 500'' Aluminum Foil Roll Regular Duty','Aluminum Foil Products'),
('VT-0116','[1ct] 24" x 500'' Aluminum Foil Roll Heavy Duty','Aluminum Foil Products'),
('VT-0117','[500 ct] 7" Standard Weight Aluminum Foil Pans | Round','Aluminum Foil Products'),
('VT-0118','[500 ct] 8" Standard Weight Aluminum Foil Pans | Round','Aluminum Foil Products'),
('VT-0119','[500 ct] 9" Standard Weight Aluminum Foil Pans | Round','Aluminum Foil Products'),
('VT-0120','[500 ct] 7" OPS Dome Lids for Foil Pans | Round | Clear','Aluminum Foil Products'),
('VT-0121','[500 ct] 8" OPS Dome Lids for Foil Pans | Round | Clear','Aluminum Foil Products'),
('VT-0122','[500 ct] 9" OPS Dome Lids for Foil Pans | Round | Clear','Aluminum Foil Products'),
('VT-0123','[50 ct] Full Size Foil Steam Table Pan 2.91" Depth | Deep','Aluminum Foil Products'),
('VT-0124','[100 ct] Half Size Foil Steam Table Pan 2.48" Depth | Deep','Aluminum Foil Products'),
('VT-0125','[100 ct] Half Size Foil Steam Table Pan 1.65" Depth | Shallow','Aluminum Foil Products'),
('VT-0126','[100 ct] Half Size Foil Steam Table Pan Lid','Aluminum Foil Products'),
('VT-0127','[50 ct] Full Size Foil Steam Table Pan Lid','Aluminum Foil Products'),
('VT-0128','[3,000 Sheets] 9" x 10.75" Food Service Pop-up Aluminum Foil Sheets','Aluminum Foil Products'),
('VT-0129','12" x 10.75" Food Service Pop-up Aluminum Foil Sheets','Aluminum Foil Products'),
('VT-0130','10 3/4" x 14" Insulated Foil Sandwich Wrap Sheets','Aluminum Foil Products'),
('VT-0131','[2,500ct] 1 oz PP Plastic Portion Cups | Clear','Portion Cups'),
('VT-0132','[2,500ct] 1.5 oz PP Plastic Portion Cups | Clear','Portion Cups'),
('VT-0133','[2,500ct] 2 oz PP Plastic Portion Cups | Clear','Portion Cups'),
('VT-0134','[2,500ct] 3.25 oz PP Plastic Portion Cups | Clear','Portion Cups'),
('VT-0135','[2,500ct] 4 oz PP Plastic Portion Cups | Clear','Portion Cups'),
('VT-0136','[2,500ct] 1 oz PP Plastic Portion Cups | Black','Portion Cups'),
('VT-0137','[2,500ct] 2 oz PP Plastic Portion Cups | Black','Portion Cups'),
('VT-0138','[2,500ct] 3.25 oz PP Plastic Portion Cups | Black','Portion Cups'),
('VT-0139','[2,500ct] 4 oz PP Plastic Portion Cups | Black','Portion Cups'),
('VT-0140','[2,500ct] 1 oz PET Plastic Portion Cup Lids | Clear','Portion Cups'),
('VT-0141','[2,500ct] 1.5 oz PET Plastic Portion Cup Lids | Clear','Portion Cups'),
('VT-0142','[2,500ct] 2 oz PET Plastic Portion Cup Lids | Clear','Portion Cups'),
('VT-0143','[2,500ct] 3.25-5 oz PET Plastic Portion Cup Lids | Clear','Portion Cups'),
('VT-0144','[1,000 ct] 1/6 Size White "Thank You" Standard-Duty PS T-Shirt Bags | 0.47 Mil','Bags'),
('VT-0145','[250ct] 10" x 6.7" x 12" Kraft Paper Customizable Shopping Bags with Handles | Natural','Bags'),
('VT-0146','[250ct] 13" x 7" x 13" Kraft Paper Customizable Shopping Bags with Handles | Natural','Bags'),
('VT-0147','[250ct] 10" x 5" x 13" Kraft Paper Customizable Shopping Bags with Handles | Natural','Bags'),
('VT-0148','[250ct] 13" x 7" x 17" Kraft Paper Customizable Shopping Bags with Handles | Natural','Bags'),
('VT-0149','2 lb. Kraft Paper Bag - 500/Bundle','Bags'),
('VT-0150','4 lb. White Paper Bag - 500/Bundle','Bags'),
('VT-0151','6 lb. White Paper Bag - 500/Bundle','Bags'),
('VT-0152','8 lb. White Paper Bag - 500/Bundle','Bags'),
('VT-0153','[100 ct] 55-60 Gallon 38" x 58" Low Density Trash Bags | 1.2 Mil','Janitorial and Cleaning'),
('VT-0154','[100 ct] 33 Gallon 38" x 58" Low Density Trash Bags | 1.2 Mil','Janitorial and Cleaning'),
('VT-0155','[100 ct] 45 Gallon 38" x 58" Low Density Trash Bags | 1.2 Mil','Janitorial and Cleaning'),
('VT-0156','[4ct] 1 Gallon Floor Cleaner | Lavender Scent','Janitorial and Cleaning'),
('VT-0157','[4ct] 1 Gallon Heavy Duty Oven & Grill Cleaner','Janitorial and Cleaning'),
('VT-0158','[4ct] Dish One Soap 1 Gallon Pot & Pan Cleaner','Janitorial and Cleaning'),
('VT-0159','[6ct] 1 Gallon Bleach Cleaner','Janitorial and Cleaning'),
('VT-0160','[3ct] 1 Gallon Bleach Cleaner Clorox','Janitorial and Cleaning'),
('VT-0161','[240ct] 8 oz PP Plastic Heavy Duty Deli Containers with Lids | Microwavable | Clear','Deli Containers'),
('VT-0162','[240ct] 12 oz PP Plastic Heavy Duty Deli Containers with Lids | Microwavable | Clear','Deli Containers'),
('VT-0163','[240ct] 16 oz PP Plastic Heavy Duty Deli Containers with Lids | Microwavable | Clear','Deli Containers'),
('VT-0164','[240ct] 24 oz PP Plastic Heavy Duty Deli Containers with Lids | Microwavable | Clear','Deli Containers'),
('VT-0165','[240ct] 32 oz PP Plastic Heavy Duty Deli Containers with Lids | Microwavable | Clear','Deli Containers'),
('VT-0166','[3,000ct] 7.8" Plastic Wrapped Bamboo Round Chopsticks','Chopsticks'),
('VT-0167','[2,000ct] 9" Twin Paper-Wrapped Bamboo Chopsticks-knots','Chopsticks'),
('VT-0168','12" x 12" Black Check Deli Sandwich Wrap Paper - 5,000/Case','Deli Sandwich Wrap'),
('VT-0169','12" x 12" Red Check Deli Sandwich Wrap Paper - 5,000/Case','Deli Sandwich Wrap'),
('VT-0170','6" x 10 3/4" Customizable Interfolded White Deli Wrap Wax Paper - 6,000/Case','Deli Sandwich Wrap'),
('VT-0171','8" x 10 3/4" Customizable Interfolded White Deli Wrap Wax Paper - 6,000/Case','Deli Sandwich Wrap'),
('VT-0172','10" x 10 3/4" Customizable Interfolded White Deli Wrap Wax Paper - 6,000/Case','Deli Sandwich Wrap'),
('VT-0173','12" x 10 3/4" Customizable Interfolded White Deli Wrap Wax Paper - 6,000/Case','Deli Sandwich Wrap'),
('VT-0174','15" x 10 3/4" Customizable Interfolded White Deli Wrap Wax Paper - 6,000/Case','Deli Sandwich Wrap'),
('VT-0175','Specialty Quality Packaging #50 1/2 lb. Red Plaid Paper Food Tray - 1,000/Case','Food Trays'),
('VT-0176','Specialty Quality Packaging #100 1 lb. Red Plaid Paper Food Tray - 1,000/Case','Food Trays'),
('VT-0177','Specialty Quality Packaging #200 2 lb. Red Plaid Paper Food Tray - 1,000/Case','Food Trays'),
('VT-0178','Specialty Quality Packaging #300 3 lb. Red Plaid Paper Food Tray - 500/Case','Food Trays'),
('VT-0179','Specialty Quality Packaging #500 5 lb. Red Plaid Paper Food Tray - 500/Case','Food Trays'),
('VT-0180','[3,000ct] 15" x 17" 2-Ply Dinner Napkins | 1/8 Fold | White','Napkins & Paper Products'),
('VT-0181','[4,000ct] 9" x 9" 1-Ply Beverage Napkins | 1/4 Fold | White','Napkins & Paper Products'),
('VT-0182','[4,000ct] 9" x 9" 1-Ply Beverage Napkins | 1/4 Fold | Black','Napkins & Paper Products'),
('VT-0183','[6,000ct] 6.3" x 8.3" 2-Ply Dispenser Napkins | Single Fold | White','Napkins & Paper Products'),
('VT-0184','[9,000ct] 7" x 13.4" 1-Ply Napkins | Tall-Fold | 1/6 Fold | White','Napkins & Paper Products'),
('VT-0185','[6,000ct] 12" x 12" 1-Ply Lunch Napkins | 1/4 Fold | White','Napkins & Paper Products'),
('VT-0186','[4,000ct] 17" x 17" 1-Ply Dinner Napkins | 1/4 Fold | White','Napkins & Paper Products'),
('VT-0187','[6,000ct] 8" x 13" 1-Ply Dispenser Napkins | Single Fold | Kraft','Napkins & Paper Products'),
('VT-0188','[4,000ct] 8.8" x 9" Multifold Paper Hand Towel | White','Napkins & Paper Products'),
('VT-0189','[6 Rolls] 7.8" Hardwound Roll Towels | White | 800''','Napkins & Paper Products'),
('VT-0190','[6 Rolls] 7.8" Hardwound Roll Towels | Brown | 800''','Napkins & Paper Products'),
('VT-0191','2-Ply 720'' Universal Jumbo Toilet Paper Roll with 9" Diameter - 12/Case','Napkins & Paper Products')
on conflict(sku) do update set name_en=excluded.name_en, category=excluded.category;
-- Only these RPCs allow customers to create an order and administrators to mutate.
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
 if jsonb_array_length(p_items) not between 1 and 191 or octet_length(p_items::text)>40000 then raise exception 'Invalid item count'; end if;
 -- Prevent accidental/malicious oversized submission bursts (serializes requests by user).
 perform pg_advisory_xact_lock(hashtextextended(uid::text,13));
 if (select count(*) from public.orders where customer_id=uid and created_at>now()-interval '1 minute')>=5 then raise exception 'Too many orders'; end if;
 for row_item in select value from jsonb_array_elements(p_items) loop
  sku_in:=row_item->>'sku';
  if sku_in is null or sku_in=any(seen) or coalesce(row_item->>'qty','') !~ '^[1-9][0-9]{0,3}$' then raise exception 'Invalid SKU or quantity'; end if;
  qty_in:=(row_item->>'qty')::integer;
  select name_en into product_name from public.velvet13_products where sku=sku_in;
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
 if not exists(select 1 from public.owners where id=auth.uid()) then raise exception 'Forbidden'; end if;
 select status,items into old_status,order_items from public.orders where id=p_id for update;
 if not found then raise exception 'Unknown order'; end if;
 if old_status=p_status then return; end if;
 if not ((old_status='Pending' and p_status in ('Confirmed','Cancelled')) or (old_status='Confirmed' and p_status in ('Processing','Cancelled')) or (old_status='Processing' and p_status in ('Shipped','Cancelled')) or (old_status='Shipped' and p_status='Delivered')) then raise exception 'Invalid transition'; end if;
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
create or replace function public.velvet13_update_product(p_sku text,p_stock integer,p_url text,p_license text,p_verified boolean) returns void
language plpgsql security definer set search_path=pg_catalog,public as $$
begin
 if not exists(select 1 from public.owners where id=auth.uid()) then raise exception 'Forbidden'; end if;
 if p_stock<0 or p_stock>100000000 then raise exception 'Invalid stock'; end if;
 update public.velvet13_products set stock=p_stock where sku=p_sku; if not found then raise exception 'Unknown SKU'; end if;
 if p_url is null then delete from public.product_photos where sku=p_sku;
 elsif p_url !~ '^https://[^[:space:]]+$' or length(p_url)>2048 or nullif(btrim(p_license),'') is null or length(p_license)>1000 or p_verified is distinct from true then raise exception 'Photo permission and match required';
 else insert into public.product_photos(sku,url,license,verified) values(p_sku,p_url,p_license,true) on conflict(sku) do update set url=excluded.url,license=excluded.license,verified=true; end if;
end $$;
-- Worker only. SECURITY DEFINER functions have their PUBLIC execute privilege removed.
create or replace function public.velvet13_claim_mail() returns jsonb
language plpgsql security definer set search_path=pg_catalog,public as $$
declare o uuid; payload jsonb;
begin
 select order_id into o from public.velvet13_mail_queue where sent_at is null and attempts<5 and (locked_until is null or locked_until<now()) order by created_at for update skip locked limit 1;
 if not found then return null; end if;
 update public.velvet13_mail_queue set attempts=attempts+1,locked_until=now()+interval '5 minutes' where order_id=o;
 select jsonb_build_object('id',id,'customer',customer,'items',items,'created_at',created_at) into payload from public.orders where id=o; return payload;
end $$;
create or replace function public.velvet13_finish_mail(p_id uuid,p_success boolean) returns void
language plpgsql security definer set search_path=pg_catalog,public as $$
begin
 update public.velvet13_mail_queue set sent_at=case when p_success then now() else null end,locked_until=case when p_success then null else now()+interval '10 minutes' end,last_error=case when p_success then null else 'SMTP or worker failure' end where order_id=p_id and sent_at is null;
end $$;
revoke all on function public.velvet13_submit_order(jsonb,jsonb),public.velvet13_set_status(uuid,text),public.velvet13_update_product(text,integer,text,text,boolean),public.velvet13_claim_mail(),public.velvet13_finish_mail(uuid,boolean) from public,anon,authenticated;
grant execute on function public.velvet13_submit_order(jsonb,jsonb),public.velvet13_set_status(uuid,text),public.velvet13_update_product(text,integer,text,text,boolean) to authenticated;
grant execute on function public.velvet13_claim_mail(),public.velvet13_finish_mail(uuid,boolean) to service_role;
create or replace function public.velvet13_availability() returns table(sku text,available boolean)
language sql stable security definer set search_path=pg_catalog,public as $$ select p.sku, case when p.stock is null then null else p.stock>0 end from public.velvet13_products p $$;
revoke all on function public.velvet13_availability() from public;
grant execute on function public.velvet13_availability() to anon,authenticated;
commit;
-- Owner enrollment: after the intended owner confirms email, execute manually using their verified UUID:
-- insert into public.owners(id) values ('OWNER_UUID') on conflict do nothing;


-- Run after schema_v13.sql or against V13. Existing users/orders preserved.
BEGIN;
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
  (o.customer_id=auth.uid() OR EXISTS(SELECT 1 FROM public.owners WHERE id=auth.uid()));
$$;
REVOKE ALL ON FUNCTION public.velvet14_mail_state(uuid) FROM public;
GRANT EXECUTE ON FUNCTION public.velvet14_mail_state(uuid) TO authenticated;
COMMIT;

