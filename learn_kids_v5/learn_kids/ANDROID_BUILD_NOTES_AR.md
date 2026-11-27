# تجهيز بناء Android السحابي

تمت إضافة `.github/workflows/android-build.yml` لتفادي الحاجة إلى تثبيت Flutter وAndroid SDK على هاتف المالك أو داخل بيئة العمل الحالية.

## ما يفعله سير العمل
1. يعمل على GitHub Actions عند تشغيله يدويًا، أو عند دفع تغييرات محددة إلى `main`.
2. يجهز Java 17 وFlutter Stable.
3. ينشئ مجلد Android باستخدام `com.mohamed.learnkids`.
4. يتحقق من ظهور معرّف الحزمة في ملفات Android.
5. يشغل `flutter pub get` و`flutter analyze`.
6. يبني APK debug للاختبار وAAB release غير موقّع.
7. يرفع الناتجين كـ Actions Artifacts.

## حدود النسخة
- لا توجد مفاتيح توقيع داخل المستودع.
- ملف AAB غير موقّع وغير جاهز للرفع إلى Google Play.
- نجاح البناء لا يثبت وحده سلامة الكاميرا أو اتصال الذكاء الاصطناعي أو تدفق الرصيد؛ يلزم اختبار على جهاز حقيقي.
- لم يتم تعديل نشر Vercel أو قاعدة Supabase من خلال هذا التغيير.
