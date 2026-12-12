# التشغيل والاستخدام الآمن | Operations and Safe Use

## تشغيل MMO | Run MMO

**العربية:** افتح PowerShell داخل مجلد المستودع، ثم شغّل الملف الرئيسي:

**English:** Open PowerShell in the repository directory, then run the main entry point:

```powershell
.\\MMO.ps1
```

**العربية:** راجع رسالة الإعداد، ثم اختر Start monitoring. استخدم Ctrl+C لإيقاف المراقبة.

**English:** Review the setup notice, select Start monitoring, and press Ctrl+C to stop monitoring.

## جرد النظام للقراءة فقط | Read-Only System Audit

**العربية:** يصدر السكربت تقارير CSV عن عناصر بدء التشغيل والمهام المجدولة والخدمات، دون تعديل إعدادات Windows.

**English:** The script exports CSV reports about startup entries, scheduled tasks, and services without changing Windows settings.

```powershell
.\\scripts\\ReadOnly-System-Audit.ps1
```

**مثال | Example:** إذا ظهر اسم خدمة ومسار ملفها في التقرير، فهذا يعني أن السكربت سجّل البيانات فقط؛ لا يعني أنه أوصى بإيقاف الخدمة.

**Example:** If a service name and executable path appear in the report, the script has only recorded the information; it has not recommended stopping the service.

## البيانات المحلية | Local Data

- `config.json` — إعدادات الجهاز / Device configuration.
- `logs/` — سجلات الأحداث / Event logs.
- `errors/` — أخطاء التطبيق / Application errors.
- `reports/` — تقارير الجرد / Inventory reports.

**العربية:** قد تحتوي هذه الملفات على أسماء مستخدمين ومسارات وأوامر تشغيل؛ لا تشاركها علنًا قبل مراجعتها.

**English:** These files may contain usernames, paths, and command lines. Review them before sharing publicly.

## حدود الإصدار | Release Limitations

**العربية:** ملفات Blocklist وWhitelist الحالية أمثلة فقط وليست محرك حظر فعالًا. كما أن هذا الإصدار لا يرفع البيانات خارجيًا ولا ينهي العمليات ولا يحذف الملفات.

**English:** The current Blocklist and Whitelist files are examples only, not an active enforcement engine. This release does not upload data externally, terminate processes, or delete files.
