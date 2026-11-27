# Learn Kids — تعليم الطفل

تطبيق Flutter عربي للمرحلة الابتدائية مع واجهة ويب PWA وخدمات خلفية منفصلة على Supabase وVercel.

## المصدر الحالي
هذا الأرشيف مبني على آخر نسخة محفوظة `learn_kids_ready_v3.zip` بتاريخ 25 نوفمبر 2026. راجع `RELEASE_STATUS_AR.md` قبل أي نشر.

## الخدمات
- Vercel project: `learn-kids`
- Production URL: https://learn-kids.vercel.app/
- Supabase project ref: `uxqrynvfbrzmudeuwdvo`
- Flutter API base: `https://uxqrynvfbrzmudeuwdvo.supabase.co/functions/v1`
- Supabase Edge Functions: `balance`, `redeem`, `explain`
- Production AI endpoint: `/api/explain`
- Model setting: `MODEL=gemini-3.8-flash` في Vercel Production (تحقق من نجاح طلب حي قبل الإعلان عن عمله).

## متغيرات البيئة السرية على الخادم فقط
- `GEMINI_API_KEY`
- `SUPABASE_URL`
- `SUPABASE_SERVICE_KEY`
- `MODEL`

لا تضع أي مفتاح سري في Flutter أو ملفات الويب أو GitHub.

## Android
- اسم الحزمة المعتمد من المالك: `com.mohamed.learnkids`.
- الأرشيف الحالي لا يحتوي مجلد `android/`؛ لذلك لم يتم تطبيق المعرّف داخل ملفات Gradle/Manifest بعد، ولم يتم إنتاج APK أو AAB.
- بعد توفير Flutter SDK وAndroid SDK، أنشئ منصة Android بهذا الأمر من جذر المشروع: `flutter create --platforms=android --org com.mohamed --project-name learnkids .` ثم تحقق أن `applicationId` و`namespace` يساويان `com.mohamed.learnkids`.
- بعدها شغّل `flutter pub get`، وافحص أذونات الكاميرا وسياسة الخصوصية، واضبط توقيع release بمفتاح keystore محفوظ بأمان، ثم `flutter build appbundle --release`.
- لا ترفع ملف AAB قبل اختبار التطبيق على جهاز Android فعلي.

## مهم قبل Google Play
راجع `RELEASE_STATUS_AR.md`. سياسة الخصوصية الحالية مسودة مراجعة وليست جاهزة للنشر حتى يتم إضافة بريد دعم حقيقي وتأكيد ممارسات مزودي الخدمة. يلزم كذلك إضافة موافقة ولي أمر فعلية قبل إرسال صور الأطفال، وعدم اعتبار المسألة الحسابية تحققًا أبويًا كافيًا.

## بناء Android تلقائيًا عبر GitHub Actions
- أُضيف سير عمل يدوي باسم **Build Learn Kids Android** في `.github/workflows/android-build.yml`.
- بعد رفع المشروع إلى مستودع GitHub على فرع `main`، افتح تبويب **Actions** وشغّل سير العمل يدويًا.
- ينشئ سير العمل ملفات Android داخل بيئة البناء السحابية، ويتحقق من معرّف الحزمة، ثم يشغّل `flutter analyze` ويبني APK تجريبيًا وAAB غير موقّع.
- تُحفظ الملفات الناتجة كـ **Artifacts** في صفحة تشغيل Action. هذا لا يرفع التطبيق إلى Google Play ولا ينشئ توقيع نشر.
- ملف AAB الناتج غير موقّع؛ يلزم إعداد توقيع release آمن قبل النشر، كما يلزم اختبار APK على جهاز حقيقي.
