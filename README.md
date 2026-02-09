# execl (Excel Viewer)

تطبيق Flutter بسيط لعرض ملفات Excel (`.xlsx` / `.xls`).

## المميزات

- اختيار ملف Excel من الجهاز (File Picker).
- قراءة كل الـ Sheets داخل الملف.
- اختيار Sheet من قائمة.
- عرض البيانات في جدول (أعمدة A/B/C... + أرقام الصفوف).
- لأداء أفضل: يعرض أول 200 صف فقط لكل Sheet.

## التشغيل

### المتطلبات

- Flutter SDK
- Dart (يأتي ضمن Flutter)

### أوامر التشغيل

```bash
flutter pub get
flutter run
```

لتشغيله على macOS مباشرة:

```bash
flutter run -d macos
```

## ملاحظات منصات (خصوصا macOS)

هذا المشروع يستخدم `file_picker` لفتح نافذة اختيار ملف، ثم يقرأ الملف كـ bytes ويحلله باستخدام حزمة `excel`.

على macOS ومع تفعيل App Sandbox، لازم entitlement للسماح بقراءة ملف يختاره المستخدم. تم إضافة هذا بالفعل:

- `macos/Runner/DebugProfile.entitlements`
- `macos/Runner/Release.entitlements`

القيمة المضافة:

- `com.apple.security.files.user-selected.read-only = true`

إذا ظهر لك خطأ مثل:

`PlatformException(ENTITLEMENT_NOT_FOUND, Either the Read-Only or Read-Write entitlement is required...)`

تأكد إن المفاتيح أعلاه موجودة ثم نفّذ:

```bash
flutter clean
flutter run -d macos
```

## كيف يشتغل؟

- `lib/main.dart`: واجهة التطبيق + اختيار الملف + قراءة Excel + عرض جدول.
- القراءة تتم عبر:
  - `Excel.decodeBytes(bytes)`
  - المرور على `excel.tables` لاستخراج الصفوف/الأعمدة

## قيود معروفة

- يتم تحميل الملف بالكامل في الذاكرة (bytes). ملفات Excel الكبيرة جدا قد تكون بطيئة.
- يتم عرض أول 200 صف فقط لتفادي ثقل واجهة الجدول.
