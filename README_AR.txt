Velvet USA Trading — V14.1 Flat / Lite
====================================
إصلاح V14: إزالة الاعتماد على مجلد resources أو source من المشروع المرفوع، وتخفيف الصور.
كل الملفات في جذر ZIP. لا توجد مجلدات. لا ترفع ملف ZIP نفسه على GitHub؛ فك الضغط أولًا.

1. خذ نسخة احتياطية من مستودعك الحالي. استخدم فرعًا تجريبيًا قبل تغيير الإنتاج.
2. ارفع الملفات بعد فك الضغط مباشرة في الصفحة الرئيسية للمستودع GitHub (ليس داخل مجلد).
   ملفات التشغيل الستة الضرورية:
   Dockerfile
   pom.xml
   VelvetApplication.java
   OrderPdf.java
   index.html
   config.js
   بقية الملفات تعليمات أو اختبارات أو SQL. لا تحتاج إلى رفع أي صور منفصلة.
   إن كانت مجلدات source/resources القديمة موجودة بالمستودع، فلا يعتمد عليها هذا الإصدار.
   يمكنك حذف النسخ المكررة بعد أخذ نسخة احتياطية، ولا تحذف بيانات قاعدة البيانات.
   حذف الملفات من أحدث نسخة لا يمحوها من تاريخ Git القديم.
3. في Render > Settings:
   Runtime: Docker
   Root Directory: فارغ (جذر المستودع)
   Dockerfile Path: ./Dockerfile
   Docker Build Context Directory: .
   Health Check Path: /healthz
   اترك Docker Command فارغًا لاستخدام أمر التشغيل في Dockerfile.
4. بعد حفظ/رفع الملفات، اختر Manual Deploy > Clear build cache & deploy.
   يجب أن يختفي خطأ COPY resources لأن Dockerfile لم يعد يطلب هذا المجلد.
   لم نختبر بناء Docker فعليًا في Render؛ احتفظ بسجل البناء لو ظهر خطأ آخر.
5. اترك متغيرات البيئة الحالية كما هي ولا تدخل أسرارًا في GitHub.
   SUPABASE_URL
   SUPABASE_PUBLIC_KEY (public anon/publishable key only)
   SUPABASE_SERVICE_ROLE_KEY (server only)
   ORDER_EMAIL = Velvetusa@outlook.com
   RESEND_API_KEY (server only)
   ORDER_FROM (verified sender)
   أو SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASSWORD, SMTP_FROM عند استضافة تسمح بذلك.
   لا تنشر service role أو كلمة السر في config.js.
6. قاعدة البيانات: إذا تم تشغيل schema_v13.sql وmigration_v14.sql في نسختك السابقة
   بالفعل، لا تحتاج إلى ترحيل جديد من أجل هذا الإصلاح. لتجهيز قاعدة جديدة فقط
   راجع schema_v13.sql ثم migration_v14.sql في Supabase SQL Editor.
   لا تخترع بيانات المخزون ولا تعيد إنشاء قاعدة الإنتاج.
7. صفحة index.html مستقلة للمعاينة. التسجيل والطلبات والإرسال الفعلي تتطلب
   خادم Render وSupabase وخدمة بريد مهيأة. لا يوجد أي بريد أُرسل أثناء الاختبار.
   لا تُعد النسخة مثبتة على Render لمجرد أن Java PDF المحلي يعمل.

صور جميع المنتجات مدمجة في HTML وليست روابط خارجية للتحميل. 191 صنفًا،
23 قسمًا، 171 صورة فوتوغرافية فريدة؛ 136 صورة مطابقة بحسب وصف المورد و55
صورة مرجعية تحتاج تحققًا من مطابقة الصنف. الصور مضغوطة WebP بدقة أصغر مع
الحفاظ على الغلاف واللوجو. راجع PHOTO_MANIFEST_V14.csv.

اختبارات تمت: JavaScript simulated DOM، تحقق عدد الاصناف والصور والترجمات،
بحث وفلترة وكميات، توليد PDF بجافا من دون مجلد resources. فحص ZIP والتأكد من
وجود جميع ملفات COPY المطلوبة في جذر الحزمة.
اختبارات غير مكتملة: Docker/Maven build على Render، المتصفح الحقيقي، قاعدة
البيانات الحية وعزل حسابات المستخدمين، الإرسال الحقيقي إلى البريد.
