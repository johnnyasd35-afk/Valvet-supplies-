# Velvet USA Trading V14
**Development release — لم يتم النشر أو تغيير الموقع الحالي.**

## العربية — المعاينة والتشغيل
1. افتح الملف `Velvet_USA_Trading_V14.html` أو `index.html` في متصفح حديث. الصور والكتالوج والترجمات مدمجة. البحث والقوائم والكميات وأدوات الطلب متاحة للمعاينة. الطلب الحقيقي وإنشاء الحساب غير متاحين حتى إعداد الخادم وقاعدة البيانات.
2. افتح ملف `PHOTO_MANIFEST_V14.csv`: لكل SKU مصدر الصورة وصفحة المورد وحالة المطابقة. جميع الـ191 صنفًا لها صورة فوتوغرافية للمورد (171 ملفًا فريدًا). 136 مطابقة بحسب وصف قائمة Danube Blue؛ 55 صورة مرجعية لصنف مشابه من Mark Distributors، وتظهر عليها إشارة مرجعية. راجعها مع المخزون الفعلي قبل البيع. أذن صاحب الطلب بإعادة استخدام صور الموردين. غلاف التسويق المُدمج من V13 صورة مُنشأة لأغراض العرض، وليس صورة مخزون حقيقية.
3. استخدم نسخة staging مستقلة من قاعدة Supabase (أو مشروعًا جديدًا). خذ نسخة احتياطية. إذا كانت نسخة V13 تعمل بالفعل نفّذ `migration_v14.sql` فقط؛ إذا كانت قاعدة جديدة أو V12 راجع `schema_v13.sql` ثم نفّذه، وبعده `migration_v14.sql`. لا تطبق الترحيل على الإنتاج قبل اختبار التوافق: صلاحيات V13 تمنع كتابة V12 المباشرة للطلبات.
4. في Supabase Auth فعّل تأكيد البريد وإعادة تعيين كلمة المرور، وحدد Site URL وRedirect URLs لنطاق الاختبار. أنشئ حساب صاحب الشركة مثل العميل ثم أكد البريد. من SQL Editor بحساب مسؤول المشروع وحده سجّل UUID لصاحب الشركة:
   `insert into public.owners(id) values ('OWNER_UUID') on conflict do nothing;`
   لا تنشر كلمات المرور أو Service Role Key أو مفاتيح البريد. لوحة الإدارة لا تظهر للعميل العادي وتتحقق الصلاحيات في الـSQL أيضًا.
5. فك ZIP وارفع محتوياته إلى مستودع GitHub تجريبي مستقل. في Render أنشئ Web Service من GitHub واختر Docker runtime، ومجلد الجذر هو مكان Dockerfile. Health Check Path: `/healthz`. لا تغيّر الخدمة المنشورة قبل نجاح اختبارات القبول. هذا المشروع يستخدم Java 17 وMaven وSpring Boot.
6. ضع متغيرات Render أدناه. عند تشغيل الخادم يتم توليد config.js من المتغيرات العامة فقط. إذا استخدمت GitHub Pages للمعاينة فهي استضافة ثابتة ولا تنفذ Java أو إرسال PDF.
7. اختبر حسابَي عميل مختلفين وحساب المالك: عدم رؤية طلبات الآخرين، طلب جديد، تنزيل PDF، وصول البريد إلى Velvetusa@outlook.com، تأكيد الطلب وإلغاءه وإعادة المخزون.
8. أدخل المخزون الحقيقي من حساب المالك بوحدة الكرتون. الخانة الفارغة تعني غير مؤكد. لا تظهر الأسعار ولا تتم عملية دفع؛ الطلب طلب شراء/عرض سعر حتى يؤكده البائع. راجع العدد الأصلي غير الواضح VT-0090 (1,2000ct) مع المورد؛ لم نفترض قيمة له.

### متغيرات Render
| Name | Value |
|---|---|
| SUPABASE_URL | Your staging Supabase HTTPS project URL |
| SUPABASE_PUBLIC_KEY | Public anon/publishable key only |
| SUPABASE_SERVICE_ROLE_KEY | Server-only secret, required for the queue |
| ORDER_EMAIL | Velvetusa@outlook.com (also server default) |
| RESEND_API_KEY | Server-only Resend API key |
| ORDER_FROM | Verified sender address/domain in Resend |

Resend HTTPS is recommended on Render free instances (SMTP outbound ports 25/465/587 are blocked on free web services per Render). Alternatively use SMTP on a network/plan which permits it: SMTP_HOST, SMTP_PORT (default 587), SMTP_USER, SMTP_PASSWORD, SMTP_FROM optional; STARTTLS required. The receiving address and verified sending address are not necessarily the same. Auth confirmation/reset messages have their own Supabase Auth mail configuration. Nothing was sent to the mailbox during development. An API-accepted message is not proof of inbox delivery. If an instance sleeps, the worker cannot process jobs until it wakes. A queue job has up to five attempts, with delays between retries; after failure, an operator must inspect the queue. The Resend idempotency key is based on the order ID; SMTP retries can duplicate a message if database acknowledgment fails. Reconcile by reference.

## English
- Standalone HTML includes multilingual 191-product/23-department catalog, photo assets, filters, typeahead, case calculator, bulk SKU input, saved products, comparison and draft order tools. The buyer account and owner workspace are connected to Supabase when configured; actual account/order/stock permissions and service delivery require staging verification.
- PDF contains customer name/business/contact/address/notes, order ID, creation time, SKU, canonical product description, case quantities and totals in cases. No prices or payment claims are invented. The PDF is a purchase order request, not a tax invoice or payment receipt. The server generates a raster-based US Letter PDF, with readable Unicode text but no selectable text layer. The accompanying PDF sample contains explicitly fictional test information.
- `PHOTO_MANIFEST_V14.csv` is the source/rights/variant audit. The 136 catalog matches are not independent physical-stock inspections. The 55 other photos are representatives, visibly labeled. User affirmed permission to reuse Danube, Mark and supplier photos. Maintain this authorization and verify product identity before production.
- Source editing: `source/` contains HTML template, JS, translations, catalog and original embedded assets. From release root: `python source/build.py` then copy `source/index.html` to `index.html`. Source build also regenerates the manifest at source/PHOTO_MANIFEST_V14.csv. The root HTML is the prepared file. Logo and cover at root are build inputs.
- Local JS unit tests: `node unit-test.cjs`. Browser acceptance test (requires installed Playwright and Chromium): `node browser-test.cjs`. Java PDF test: `java -Djava.awt.headless=true OrderPdf.java sample.pdf 3`. Build server: `docker build -t velvet-v14 .`; run `docker run --rm -p 8080:8080 velvet-v14` and check /healthz. See TEST_REPORT.md for actual results.
- If the source has pre-existing custom Supabase policies, review them before migration. Ensure private data is accessible only to authorized customers or owner. The PDF route forwards the caller's bearer identity to Supabase RLS; the service role is only for the mail worker.
- Deploy only after testing signup, verify email, reset password, two-customer isolation, owner authorization, order transitions and concurrent stock operations, PDF authorization, PDF attachment delivery, and mobile/desktop UI. No actual customer info is included in this package.

## Research and references
- https://www.danubeblue.com/ and https://markdistributorsga.com/ — supplier product photography and catalog organization. Individual URLs in photo manifest.
- https://www.webstaurantstore.com/ — specifications and catalog discovery
- https://www.imperialdade.com/ — B2B categories, ordering and business needs
- https://www.restaurantdepot.com/ — wholesale business account and purchasing patterns
- https://render.com/docs/free — service constraints; https://resend.com/docs/api-reference/emails/send-email — email API
- V14 uses its own interface/layout and Velvet branding, not a copy of a competitor's interface.
