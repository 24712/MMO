# سجل التغييرات | Changelog

## [1.0.0-beta] — 2026-12-13

### أُضيف | Added
- **العربية:** إنشاء سجلات TSV يومية للأحداث والتنبيهات والأخطاء مع سطر عناوين ثابت.  
  **English:** Added daily TSV event, alert, and error logs with stable headers.
- **العربية:** تحويل لقطة العمليات الفورية إلى TSV وإضافة بيانات PID وPPID والمسار وسطر الأوامر وحالة قوائم السماح والحظر.  
  **English:** Converted on-demand process snapshots to TSV with PID, PPID, path, command line, and list status.
- **العربية:** إضافة مقارنة إصدار السكربت قبل النشر إلى `C:\MMO\MMO.ps1`، وإضافة اختبار API وخيار فتح مجلد الأخطاء.  
  **English:** Added version-aware deployment to `C:\MMO\MMO.ps1`, an API test action, and an errors-folder menu option.
- **العربية:** إضافة مطابقة أولية لقوائم العمليات والمسارات وبصمات SHA-256، وإثراء أحداث بدء/انتهاء العمليات.  
  **English:** Added initial process, path, and SHA-256 list matching, plus richer process start/stop event details.

### حدود الاختبار | Validation Limits
- **العربية:** تم تحديث المصدر على GitHub، لكن لم يُشغّل PowerShell على Windows في بيئة التنفيذ هذه؛ يلزم اختبار Windows قبل اعتبار الوظائف معتمدة.  
  **English:** Source changes were committed to GitHub, but PowerShell could not be run on Windows in this environment; Windows validation is required before treating these features as verified.


**العربية:** يسجل هذا الملف التغييرات المهمة في MMO — Mono Monitor Defender.

**English:** This file records notable changes to MMO — Mono Monitor Defender.

## [0.2.0] — 2026-12-12

### أُضيف | Added
- **العربية:** اعتماد الاسم الرسمي MMO — Mono Monitor Defender.  
  **English:** Adopted MMO — Mono Monitor Defender as the official project name.
- **العربية:** تحديث README والتوثيق ليكون عربيًا وإنجليزيًا.  
  **English:** Updated the README and documentation to be bilingual Arabic-English.
- **العربية:** إضافة أمثلة توضيحية مع تمييزها عن البيانات الحقيقية.  
  **English:** Added illustrative examples and clearly distinguished them from real data.

## [0.1.0] — 2026-12-10

### أُضيف | Added
- **العربية:** نموذج أولي لمراقبة أحداث بدء وانتهاء العمليات باستخدام PowerShell وWMI.  
  **English:** PowerShell/WMI prototype for process start and stop event monitoring.
- **العربية:** سجلات محلية للأحداث والأخطاء بصيغة TSV.  
  **English:** Local TSV event and error logs.
- **العربية:** تحذيرات أولية للمسارات غير المعتادة.  
  **English:** Initial warnings for unusual executable paths.

### لم يُنفذ بعد | Not Implemented Yet
- **العربية:** الإيقاف التلقائي أو حذف الملفات.  
  **English:** Automatic termination or file deletion.
- **العربية:** فحص الذاكرة وحقن DLL.  
  **English:** Memory and DLL injection inspection.
- **العربية:** تحليل الشبكة وكشف MITM.  
  **English:** Network analysis and MITM detection.
- **العربية:** Telegram وESP32.  
  **English:** Telegram and ESP32 integrations.
