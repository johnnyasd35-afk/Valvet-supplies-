# Velvet USA Trading V13
**Standalone development package. Not deployed.** The published V12 site, GitHub repo, Render service and production database have not been modified.

## العربية — التشغيل
1. افتح `Velvet_USA_Trading_V13.html` في متصفح حديث للمعاينة، أو افتح `index.html` من هذه الحزمة. الغلاف واللوجو والكتالوج والترجمات مدمجة بالملف. التصفح والكميات والمفضلة والتصدير تعمل دون قاعدة بيانات؛ لا يمكن إنشاء حساب أو إرسال طلب فعلي في وضع المعاينة.
2. أنشئ مشروع Supabase تجريبيًا منفصلًا (أو نسخة staging من قاعدة V12). خذ نسخة احتياطية وتأكد من توافق البيانات الخاصة بك. نفّذ `schema_v13.sql` في SQL Editor. لا تنفذه في قاعدة الموقع المنشور لمجرد المعاينة؛ ترحيل الصلاحيات يمنع كتابة V12 المباشرة للطلبات.
3. في Supabase Auth فعّل تأكيد البريد، ضع عنوان موقع staging ضمن Site URL وRedirect URLs، وفعل SMTP الخاص بتأكيد الحساب واسترجاع كلمة المرور. أوقف تسجيل المستخدمين المجهولين إن لم تكن بحاجة إليه.
4. أنشئ حساب المدير مثل أي عميل، أكد بريده، وتحقق من UUID الخاص به في Auth > Users. نفّذ من SQL Editor بحساب مسؤول المشروع فقط:
   `insert into public.owners(id) values ('OWNER_UUID') on conflict do nothing;`
   لا تضع أي كلمة مرور أو رمز إداري في JavaScript. لا توجد واجهة عامة لتسجيل مدير.
5. ارفع ملفات الحزمة إلى مستودع GitHub جديد أو فرع staging. في Render أنشئ Web Service مستقلًا من المستودع، اختر Docker runtime وHealth Check Path: `/healthz`. لا تستبدل خدمة الإنتاج حتى نجاح الاختبار الكامل. Dockerfile يجهز Maven/Java 17 ويستخدم PORT الذي توفره Render.
6. اضبط متغيرات Render: `SUPABASE_URL`, `SUPABASE_PUBLIC_KEY` (anon أو publishable فقط). لا تستخدم service role في المتغير العام أو config.js. يمكن ضبط هذين القيمتين في config.js للاختبار المحلي فقط عند الاستضافة الثابتة؛ Java يقدم config.js باستخدام متغيرات الخادم عند تشغيل Docker.
7. لإرسال البريد تلقائيًا من خادم Java عند حفظ الطلب: اضبط `ORDER_EMAIL` بالبريد المستلم الحقيقي، `SUPABASE_SERVICE_ROLE_KEY` بسر الخدمة في الخادم وحده، `SMTP_HOST`, `SMTP_PORT` (587 افتراضي STARTTLS), `SMTP_USER`, `SMTP_PASSWORD`, `SMTP_FROM` الاختياري. لا ترفع الأسرار إلى GitHub. البرنامج يرسل رسائل قائمة الانتظار كل 30 ثانية عند توافر الإعداد؛ إذا نامت خدمة Render فلن يعمل العامل حتى الاستيقاظ. اختبر صندوق الوارد الفعلي. يمكن حدوث إعادة إرسال في حالة نجاح SMTP وفشل تأكيد قاعدة البيانات؛ استخدم رقم الطلب لتجنب معالجة مكررة.
8. املأ المخزون عبر حساب المدير. قيمة فارغة = غير مؤكد، وليست صفرًا. الخصم عند الانتقال من Pending إلى Confirmed، والإلغاء قبل الشحن يعيد الكميات التي تم حجزها. المخزون غير المؤكد لا يُخصم؛ الطلب طلب عرض سعر وليس شراءً مباشرًا.
9. أضف صور المنتجات: `PHOTO_MANIFEST.csv` فيه كل SKU ووصفه. احصل على الصور من المورد أو التقط صورًا خاصة بمخزونك واحتفظ بإذن الاستخدام. بعد رفع الصور إلى نطاق HTTPS موثوق، أدخل الرابط والترخيص وأكد مطابقة SKU في الإدارة. الصور القديمة غير المؤكدة لا تظهر. صورة الغلاف مُنشأة بالذكاء الاصطناعي بأسلوب فوتوغرافي للأغراض التسويقية، وليست صورة أصلية للمنتجات.
10. راجع العدد غير الواضح في VT-0090: V12 كتب 1,2000ct. احتفظنا بالنص الأصلي ولم نخمن عدد القطع. راجع ترجمات وقياسات الكتالوج مع المورد قبل إطلاقه. بيانات المخزون والأسعار والعنوان والبريد لم تُخترع.

## English — deployment
- Preview: open the standalone HTML. The live app requires Supabase Auth and the SQL schema.
- Deploy a **separate staging GitHub branch/repository and Render Docker web service** first. Set `SUPABASE_URL` and `SUPABASE_PUBLIC_KEY` on Render. SQL migration is intentionally separate, preserves V12 records, and revokes old direct insert/update grants; it is not backward-compatible with V12 clients that write directly.
- Confirm the intended owner's email and add the verified UUID to `public.owners` manually. The user-visible account is ordinary; the admin button is rendered only for authorized owners. RLS and security-definer operations enforce server-side authorization. Review all existing custom policies/grants in your Supabase database before a production migration.
- SMTP queue: only the server-side service-role identity can claim/finish email jobs. Set recipient and SMTP secrets via Render environment variables, never GitHub. Email delivery is not confirmed by the order UI. After five failures, an operator must inspect the queue and reset attempts after resolving the issue. Supabase confirmation/password reset email uses its own Auth SMTP configuration.
- Public clients see availability, not exact stock counts. Stock is recorded in cases. Confirmed orders reserve known stock; a request with unknown stock requires human confirmation. No payments or prices shown.
- Product IDs and English descriptions preserve all 191 V12 records. Translations are authored for this release and need business-side terminology verification. Photo manifest documents missing rights; provide authorized product photos before claiming exact SKU photography. The marketing cover is AI-generated, not SKU evidence.
- The account/order UI, search, delivery worker and owner operations are implemented, but not live-tested against a real Supabase/SMTP instance or Render container. See TEST_REPORT.md.

## Reference study
- WebstaurantStore sample product/specification and saved-list experience: https://www.webstaurantstore.com/nestle-coffee-mate-original-non-dairy-coffee-creamer-shaker-11-oz-case/110CMCNORIG.html
- Imperial Dade ordering guide (item search, saved lists, order history, quantity controls): https://www.shopapt.com/USerFIles/Images/PDF/Imperial_Dade%20Online_Ordering_Guide.pdf
- Restaurant Depot membership and order guides: https://www.restaurantdepot.com/membership/member-benefits
- Dart distributor resources: https://www.dartcontainer.com/distributors
- Dart editorial-only media terms: https://corporate.dartcontainer.com/media-resources/
- Competitors' interfaces and photography were not copied. Independent layout and original marketing cover.

## Staging acceptance checklist
- Sign up two distinct buyers.

- Confirm emails; sign in and reset password.
- Submit a request as buyer A; compare actual database row, email and inventory state.
- Buyer B cannot view buyer A's order; test via REST/RPC as well as the UI.
- Buyer B cannot call admin RPCs or insert themselves into owners.
- Owner sees both orders and customer details. Confirm order, verify stock changes; cancel before shipment and verify restoration; reject impossible transition.
- Upload one authorized SKU photograph, verify it displays, then remove it.
- Verify mail delivery, recipient, reference, retry handling and duplicate protection on your operational process.
- Test 3 languages, mobile navigation, all products, accessibility, and actual Render build.
