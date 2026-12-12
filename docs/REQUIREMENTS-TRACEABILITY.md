# تتبع المتطلبات | Requirements Traceability

**العربية:** يوضح الجدول ما إذا كان كل مطلب موجودًا في المستودع حاليًا أم ما زال ضمن الخطة.

**English:** The table shows whether each requirement currently exists in the repository or remains planned.

| المتطلب / Requirement | الدليل / Evidence | الحالة / Status |
|---|---|---|
| مراقبة Windows محليًا / Local Windows monitoring | README والسكربت / README and script | أولي / Initial |
| الإعداد الأول / First-run setup | MMO.ps1 | أولي / Initial |
| أحداث بدء وانتهاء العمليات / Process start-stop events | WMI subscriptions | أولي ويحتاج اختبار / Initial; testing pending |
| PID وPPID والمسار / PID, PPID, path | CIM metadata | حسب التوفر / Best effort |
| تحذير المسارات / Path warnings | إعدادات المسارات / Path configuration | استدلالي / Heuristic |
| سجلات TSV / TSV logs | Event writer | منفذ / Implemented |
| Blocklist وWhitelist | ملفات أمثلة / Example files | أمثلة فقط / Examples only |
| جرد Startup والمهام والخدمات / Startup, tasks, services inventory | ReadOnly-System-Audit.ps1 | موجود / Added |
| شجرة العمليات / Process tree | Roadmap | مخطط / Planned |
| فحص DLL والذاكرة / DLL and memory inspection | Roadmap | بحث / Research |
| تحليل TCP والشبكة / TCP and network analysis | Roadmap | مخطط / Planned |
| تحليل سلوك الفدية / Ransomware behavior analysis | Roadmap | مخطط / Planned |
| الاستجابة التفاعلية / Interactive response | Roadmap | مخطط / Planned |
| Telegram وWebhook / Telegram and webhook | Roadmap | مخطط / Planned |
| ESP32 وDNS | Roadmap | مستقبل / Future |

## قواعد التفسير | Interpretation Rules

**العربية:** وجود المطلب في هذه الوثيقة لا يعني أن الميزة نُفذت. كما أن المسار غير المعتاد أو الملف غير الموقع أو المنفذ المفتوح ليس دليلًا قاطعًا على وجود اختراق.

**English:** Listing a requirement here does not mean the feature has been implemented. An unusual path, unsigned file, or open port is not conclusive evidence of compromise.

**العربية:** أي فحص متقدم أو إرسال خارجي يحتاج تحليل صلاحيات ومخاطر واختبارات وموافقة صريحة.

**English:** Advanced inspection or external data transfer requires privilege and risk analysis, testing, and explicit user consent.
