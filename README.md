# Manager Barcode — قنوات النشر والتحديث الذاتي

نسخة من برنامج Manager (C# / ASP.NET Core) بقراءة وتوليد الباركود، للاستخدام الداخلي.
هذا المستودع فيه ملفات التثبيت والتحديث فقط. ملفات البرنامج نفسها في إصدارات
GitHub (releases) وبيتبني منها ملف التثبيت.

## القناتان

| القناة | إصدار التحديث (version.json) | ملف التثبيت |
| --- | --- | --- |
| test (تجربة) | `releases/download/test-channel/version.json` | `releases/download/test-channel/Manager-Barcode-Setup.exe` |
| main (أساسي) | `releases/download/main-channel/version.json` | `releases/download/main-channel/Manager-Barcode-Setup.exe` |

البرنامج المثبّت بيقرأ `channel.txt` من مجلد تثبيته، وبيبص على `version.json`
بتاعة القناة دي كل مرة يتفتح. لو النسخة على القناة أحدث، بينزّل
`manager-barcode-win64.zip`، بيتأكد من `sha256`، بيفكها، وبيستبدل مجلد `app`
(القديم بيتحفظ في `app.old` لحد ما الجديدة تشتغل، ولو ماشتغلتش بيرجع للقديمة).

بيانات المستخدم في `Documents\Manager.io` خارج مجلد البرنامج، فالتحديث
وإلغاء التثبيت مابيلمسوهاش.

## هيكل مجلد التثبيت

```
ManagerBarcode\
  ManagerBarcode.cmd     الأيقونة بتشغّل الملف ده
  updater.ps1            فحص التحديث + تشغيل السيرفر
  channel.txt            test أو main
  version.json           النسخة المثبتة
  manifest.txt           ملفات البرنامج (علشان التحديث ميمسحش أي بيانات)
  app\                   ملفات البرنامج (بتتستبدل عند التحديث)
  app.old\               النسخة السابقة (للمراجعة أو الرجوع)
  logs\update.log        سجل التحديثات
```

## بناء نسخة جديدة

من GitHub → Actions → `publish-channel` → Run workflow:

- `channel`: `test` أو `main`
- `version`: رقم النسخة، مثال `26.12.25`
- `base_tag`: الإصدار اللي فيه ملفات البرنامج (مثال `v26.12.24`)
- `publish`: `false` للبناء والاختبار بس، `true` للرفع على القناة

الـ workflow بيعمل: ينزّل ملفات البرنامج من الإصدار الأساسي، يبني ملف التثبيت
بـ NSIS، **يعمل اختبار حقيقي على ويندوز** (تثبيت صامت، فحص الاختصارات
والريجستري، تحديث وهمي من نسخة أعلى، تشغيل السيرفر والتأكد إنه بيرد، إلغاء
تثبيت)، وبعدين يرفع `manager-barcode-win64.zip` و`Manager-Barcode-Setup.exe`
و`version.json` على إصدار القناة. `version.json` بيترفع آخر واحد.

## الملفات

- `launcher/updater.ps1` — الفحص والتحديث وتشغيل السيرفر
- `launcher/ManagerBarcode.cmd` — اللي الأيقونة بتشغّله
- `installer/manager-barcode.nsi` — ملف تثبيت NSIS (قناتين من نفس الملف)
- `installer/README-AR.txt` — تعليمات الاستخدام اللي بتتحط مع البرنامج
- `assets/manager.ico` — الأيقونة

## الترخيص

المشروع الأصلي Manager مرخّص FSL-1.1-Apache-2.0 (NGSoftware). التعديل
والاستخدام الداخلي مسموح؛ البيع أو تقديمه كمنتج منافس ممنوع. راجع `LICENSE.md`.
