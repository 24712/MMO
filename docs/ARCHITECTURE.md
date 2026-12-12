# معمارية النظام | System Architecture

## 1. الهدف | Purpose

**العربية:** MMO — Mono Monitor Defender أداة محلية لمراقبة نظام Windows والتنبيه عن النشاط غير المعتاد. تركز النسخة الأولية على رصد بدء العمليات وانتهائها وحفظ الأحداث محليًا.

**English:** MMO — Mono Monitor Defender is a local Windows monitoring and alerting utility. The initial version focuses on observing process starts and exits and storing events locally.

**العربية:** الأداة ليست بديلًا عن Microsoft Defender أو مضاد الفيروسات أو EDR أو جدار الحماية.

**English:** The tool does not replace Microsoft Defender, antivirus software, EDR, or a firewall.

## 2. تدفق البيانات | Data Flow

**العربية:** يوضح المثال التالي مسار الحدث من Windows إلى سجل TSV.

**English:** The example below shows how an event moves from Windows into a TSV log.

```text
Windows WMI Event
       |
       v
PowerShell Event Handler
       |
       +----> Process Metadata (CIM)
       |
       v
Path Heuristic
       |
       v
TSV Writer ---> logs/
       |
       +------> errors/
```

## 3. الوحدات | Modules

| الوحدة / Module | الوظيفة / Responsibility | الحالة / Status |
|---|---|---|
| الإعداد / Setup | إنشاء الإعدادات والمجلدات / Create config and folders | منفذ / Implemented |
| مراقبة العمليات / Process Monitor | رصد البدء والانتهاء / Observe start and exit | أولي / Initial |
| جمع البيانات / Metadata | PID وPPID والمسار / PID, PPID, path | حسب التوفر / Best effort |
| تحليل المسار / Path Heuristic | التحذير من مسارات محددة / Warn on selected paths | أساسي / Basic |
| السجلات / Logging | كتابة TSV / Write TSV records | منفذ / Implemented |
| الاستجابة / Response | إيقاف أو عزل أو حذف / Stop, quarantine, delete | غير منفذ / Not implemented |
| الشبكة / Network | ربط الاتصالات بالعمليات / Map connections to processes | مخطط / Planned |
| الذاكرة / Memory | فحص DLL والذاكرة والخيوط / Inspect DLLs, memory, threads | بحث / Research |
| التكاملات / Integrations | Webhook وTelegram / Webhook and Telegram | مخطط / Planned |

## 4. بنية السجل | Log Schema

**العربية:** يتكون السجل من خمسة حقول: Timestamp وLevel وSource وTarget وDetails. تُنظف النصوص من علامات الجدولة والأسطر الجديدة قبل الكتابة.

**English:** Each log record has five fields: Timestamp, Level, Source, Target, and Details. Dynamic text is sanitized to remove tabs and line breaks before writing.

**مثال | Example:**
```text
2026-12-12 10:15:00    WARNING    ProcessStart    "C:\\Users\\Demo\\Temp\\sample.exe"    "Unusual path; review required"
```
**العربية:** هذا سجل افتراضي للتوضيح، وليس نتيجة فحص حقيقية.  
**English:** This is a fictional example record, not a real scan result.

## 5. حدود الأمان | Safety Boundaries

**العربية:** التحذير الاستدلالي ليس إثباتًا للإصابة. لا ينهي الإصدار الحالي العمليات ولا يحذف الملفات ولا ينشئ تشغيلًا تلقائيًا خفيًا ولا يرفع بيانات إلى الإنترنت.

**English:** A heuristic warning is not proof of infection. The current release does not terminate processes, delete files, create hidden persistence, or upload data to the internet.

## 6. القيود | Known Limitations

**العربية:** قد تختلف بيانات العمليات حسب صلاحيات المستخدم وإصدار Windows، وقد تنتهي العملية قبل جمع بياناتها. وجود ملف في مجلد مؤقت لا يعني وحده أنه ضار.

**English:** Process metadata may vary with user permissions and Windows version, and a process may exit before its metadata is collected. A file in a temporary directory is not inherently malicious.
