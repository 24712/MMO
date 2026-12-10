# MMO — Mono Monitor Defender

**العربية:** ‏MMO اختصار لاسم **Mono Monitor Defender (مونو مونيتور ديفندر)**، وهو مشروع مفتوح التطوير لأداة محلية لمراقبة أنشطة نظام Windows، وجمع مؤشرات التشغيل، وتسجيل الأحداث، وإظهار التنبيهات التي تساعد المستخدم على فحص السلوك غير المعتاد.

**English:** **MMO** stands for **Mono Monitor Defender**. It is an evolving, local-first Windows monitoring utility that observes system activity, collects operational indicators, records events, and raises alerts to help users investigate unusual behavior.

> **تنبيه | Notice**
>
> **العربية:** ‏MMO في مرحلته الحالية نموذج أولي للمراقبة والتنبيه، وليس برنامج مكافحة فيروسات متكاملًا أو بديلًا عن EDR أو جدار الحماية. لا ينفذ الإصدار الحالي إيقافًا خفيًا للعمليات أو حذفًا تلقائيًا للملفات أو عزلًا تلقائيًا.
>
> **English:** MMO is currently a monitoring and alerting prototype, not a full antivirus, EDR, or firewall replacement. The current release does not silently terminate processes, automatically delete files, or perform automatic quarantine.

## حالة المشروع | Project Status

| المكوّن / Component | الحالة بالعربية / Arabic status | Status in English |
|---|---|---|
| نقطة تشغيل PowerShell / PowerShell entry point | تنفيذ أولي | Initial implementation |
| الإعداد المحلي الأول / First-run setup | موجود | Implemented |
| مراقبة بدء وانتهاء العمليات / Process start-stop monitoring | تنفيذ أولي يحتاج اختبار Windows | Initial implementation; Windows validation pending |
| سجلات TSV للأحداث والأخطاء / TSV event and error logs | موجودة | Implemented |
| التحذير من المسارات غير المعتادة / Unusual-path heuristic | تحذير استدلالي فقط | Heuristic warning only |
| إنهاء العمليات أو حذف الملفات تلقائيًا / Automatic termination or deletion | غير منفذ | Not implemented |
| فحص الذاكرة وحقن DLL / Memory and DLL injection inspection | ضمن البحث والتطوير | Research/planned |
| تحليل الشبكة وMITM / Network and MITM analysis | مخطط | Planned |
| Telegram وWebhook وn8n | مخطط وغير مفعّل | Planned and disabled |
| تكامل ESP32 وDNS | مرحلة مستقبلية منفصلة | Separate future phase |

## المتطلبات | Requirements

**العربية:**
- Windows 10 أو Windows 11.
- Windows PowerShell 5.1 أو إصدار أحدث.
- صلاحيات المستخدم العادي تكفي للمراقبة الأساسية؛ قد تتطلب بعض بيانات العمليات صلاحيات إضافية.
- لا تحتاج النسخة الأولية إلى وحدات PowerShell خارجية.

**English:**
- Windows 10 or Windows 11.
- Windows PowerShell 5.1 or later.
- Standard user permissions are sufficient for basic monitoring; some process metadata may require elevated permissions.
- The initial release does not require third-party PowerShell modules.

## التشغيل السريع | Quick Start

**العربية:**
1. نزّل المستودع أو استنسخه.
2. افتح Windows PowerShell داخل مجلد المشروع.
3. شغّل الأمر التالي:

**English:**
1. Download or clone this repository.
2. Open Windows PowerShell in the project directory.
3. Run the following command:

```powershell
.\MMO.ps1
```

**العربية:** عند التشغيل الأول، راجع رسالة الإعداد ووافق على إنشاء ملف الإعداد المحلي. بعد ذلك اختر **Start monitoring** من القائمة، واضغط **Ctrl+C** لإيقاف المراقبة.

**English:** On first launch, review the setup notice and approve creation of the local configuration file. Then select **Start monitoring** from the menu. Press **Ctrl+C** to stop monitoring.

**مثال | Example:** إذا منع إعداد تنفيذ PowerShell تشغيل السكربت، راجع سياسة جهازك وتعليمات مسؤول النظام. لا تغيّر سياسة التنفيذ على مستوى الجهاز عشوائيًا. ويمكن استخدام نطاق الجلسة الحالية فقط بعد فهم أثره وموافقة مسؤول الجهاز.

If PowerShell execution policy prevents the script from running, review your device policy and administrator guidance. Do not weaken the machine-wide policy blindly. A process-scoped execution-policy change should only be considered after understanding its effect and obtaining authorization.

## الملفات المحلية | Local Files

**العربية:** ينشئ البرنامج مجلدات وملفات التشغيل محليًا بجوار السكربت:

**English:** The application creates local runtime folders and files beside the script:

- `config.json` — إعدادات الجهاز المحلية / Local machine configuration.
- `logs/ ` — سجلات الأحداث بصيغة TSV / TSV event logs.
- `errors/ ` — سجلات أخطاء البرنامج / Application error logs.
- `reports/` — تقارير الجرد الاختيارية / Optional inventory reports.

**العربية:** ملف `config.example.json` نموذج آمن يمكن مشاركته. لا ترفع كلمات المرور أو رموز البوتات أو روابط Webhook الخاصة أو سجلات جهازك الشخصية إلى GitHub.

**English:** `config.example.json` is a safe shareable template. Never commit passwords, bot tokens, private webhook URLs, or personal machine logs to GitHub.

## صيغة السجلات | Log Format

**العربية:** يستخدم MMO خمسة أعمدة في كل سجل TSV: الوقت، المستوى، المصدر، الهدف، والتفاصيل. تُنظّف النصوص المتغيرة من علامات الجدولة والأسطر الجديدة حتى لا تفسد بنية السجل.

**English:** MMO uses five columns in each TSV record: timestamp, level, source, target, and details. Dynamic text is sanitized to prevent tabs and line breaks from corrupting the log structure.

```text
Timestamp    Level    Source    Target    Details
```

**مثال توضيحي | Illustrative example:**
```text
2026-12-10 14:30:00    WARNING    ProcessStart    "C:\\Users\\Example\\AppData\\Local\\Temp\\demo.exe"    "Unusual path; investigate"
```

هذا مثال توضيحي وليس سجلًا حقيقيًا من جهاز مستخدم. / This is an illustrative example, not a real user-device log.

## نموذج الأمان | Safety Model

**العربية:**
- المراقبة والتسجيل أولًا؛ أي إجراء استجابة يحتاج تصميمًا مستقلًا وموافقة صريحة.
- التحذير من المسارات غير المعتادة لا يثبت وجود برمجية خبيثة.
- لا تُنشأ استثناءات Defender ولا مهام بدء تشغيل خفية ولا تُرسل بيانات إلى الخارج في هذه النسخة.
- اختبر البرنامج داخل جهاز افتراضي تجريبي قبل الاعتماد عليه.

**English:**
- Monitoring and logging come first; response actions require separate design and explicit consent.
- An unusual-path warning is not proof of malware.
- This release does not create Defender exclusions, hidden startup tasks, or remote telemetry uploads.
- Test the software in a disposable virtual machine before relying on it.

## هيكل المستودع | Repository Layout

```text
MMO/
├── MMO.ps1
├── FT-Monitor-Defender.ps1   # Legacy entry point / نقطة تشغيل قديمة
├── config.example.json
├── blocklist.example.json
├── whitelist.example.json
├── scripts/
│   └── ReadOnly-System-Audit.ps1
├── docs/
│   ├── ARCHITECTURE.md
│   ├── ROADMAP.md
│   ├── OPERATIONS.md
│   └── REQUIREMENTS-TRACEABILITY.md
├── README.md
├── CHANGELOG.md
├── SECURITY.md
└── .gitignore
```

## التوثيق | Documentation

- [معمارية النظام / System Architecture](docs/ARCHITECTURE.md)
- [خارطة التطوير / Development Roadmap](docs/ROADMAP.md)
- [دليل التشغيل / Operations Guide](docs/OPERATIONS.md)
- [تتبع المتطلبات / Requirements Traceability](docs/REQUIREMENTS-TRACEABILITY.md)
- [سياسة الأمان / Security Policy](SECURITY.md)
- [سجل التغييرات / Changelog](CHANGELOG.md)

## الاسم والاختصار | Name and Acronym

**العربية:** الاسم المعتمد للمشروع هو **MMO — Mono Monitor Defender**. لا يُستخدم اسم FT Monitor Defender بوصفه الاسم الرسمي؛ قد يظهر فقط في اسم ملف قديم للتوافق مع الإصدارات السابقة إلى حين إزالته.

**English:** The official project name is **MMO — Mono Monitor Defender**. FT Monitor Defender is not the official product name; it may appear only in a legacy filename for backward compatibility until that file is retired.

## الترخيص | License

**العربية:** لم يُحدَّد ترخيص مفتوح المصدر بعد. إلى أن يُضاف ملف ترخيص صريح، تظل حقوق النشر محفوظة ولا يُفترض السماح بإعادة الاستخدام أو التوزيع.

**English:** No open-source license has been selected yet. Until an explicit license file is added, standard copyright applies and reuse or redistribution should not be assumed.
