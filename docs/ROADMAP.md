# خارطة التطوير | Development Roadmap

**العربية:** تفصل الخارطة بين ما هو موجود في الكود وما هو مخطط. لا نعلن اكتمال أي ميزة قبل تنفيذها واختبارها.

**English:** This roadmap separates code that exists from planned work. A feature is not marked complete until it has been implemented and tested.

## المرحلة 0 — تأسيس المشروع | Phase 0 — Project Foundation

- [x] **العربية:** إنشاء المستودع والتوثيق الأساسي.  
  **English:** Create the repository and baseline documentation.
- [x] **العربية:** إضافة نماذج إعدادات لا تحتوي على أسرار.  
  **English:** Add configuration templates without secrets.
- [x] **العربية:** استبعاد السجلات المحلية من Git.  
  **English:** Exclude local logs from Git.

## المرحلة 1 — مراقبة العمليات | Phase 1 — Process Monitoring

- [x] **العربية:** إنشاء الإعداد المحلي عند أول تشغيل.  
  **English:** Create local configuration on first run.
- [x] **العربية:** تسجيل أحداث بدء وانتهاء العمليات عبر WMI.  
  **English:** Record process start and stop events through WMI.
- [x] **العربية:** جمع PID وPPID والمسار وسطر الأوامر عند توفرها.  
  **English:** Collect PID, PPID, path, and command line when available.
- [ ] **العربية:** اختبار Windows 10 وWindows 11.  
  **English:** Test on Windows 10 and Windows 11.
- [ ] **العربية:** إضافة اختبارات آلية وتدوير للسجلات.  
  **English:** Add automated tests and log rotation.

## المرحلة 2 — جرد النظام | Phase 2 — System Inventory

- [ ] **العربية:** عرض شجرة العمليات.  
  **English:** Display the process tree.
- [ ] **العربية:** جرد Run وRunOnce والمهام المجدولة.  
  **English:** Inventory Run/RunOnce keys and scheduled tasks.
- [ ] **العربية:** جرد الخدمات وفحص التوقيعات والبصمات.  
  **English:** Inventory services and inspect signatures and hashes.

## المرحلة 3 — مراقبة الشبكة | Phase 3 — Network Monitoring

- [ ] **العربية:** ربط اتصالات TCP بمعرفات العمليات.  
  **English:** Map TCP connections to process IDs.
- [ ] **العربية:** التمييز بين الشبكة المحلية والوجهات العامة.  
  **English:** Distinguish local-network and public destinations.
- [ ] **العربية:** بناء خط أساس قبل إطلاق تنبيهات الشذوذ.  
  **English:** Establish baselines before generating anomaly alerts.

## المرحلة 4 — الفحص المتقدم | Phase 4 — Advanced Inspection

- [ ] **العربية:** جرد DLL المحملة.  
  **English:** Inventory loaded DLLs.
- [ ] **العربية:** دراسة فحص الذاكرة والخيوط بأمان.  
  **English:** Research safe memory and thread inspection.
- [ ] **العربية:** اختبار المكونات داخل جهاز افتراضي معزول.  
  **English:** Test components in an isolated virtual machine.

## المرحلة 5 — الاستجابة | Phase 5 — Response

- [ ] **العربية:** تنبيه تفاعلي مع خيارات المستخدم.  
  **English:** Interactive alerts with user choices.
- [ ] **العربية:** إيقاف مؤقت واستئناف للمراقبة.  
  **English:** Pause and resume monitoring.
- [ ] **العربية:** أي إنهاء عملية يتطلب تأكيدًا صريحًا.  
  **English:** Any process termination must require explicit confirmation.
- [ ] **العربية:** منع الحذف الصامت أو التلقائي.  
  **English:** Prevent silent or automatic deletion.

## المرحلة 6 — التكاملات | Phase 6 — Integrations

- [ ] **العربية:** Webhook اختياري بعد موافقة المستخدم.  
  **English:** Optional webhook after user opt-in.
- [ ] **العربية:** إشعارات Telegram مع حفظ الرموز خارج GitHub.  
  **English:** Telegram notifications with tokens stored outside GitHub.
- [ ] **العربية:** إبقاء الإرسال الخارجي معطلًا افتراضيًا.  
  **English:** Keep external transmission disabled by default.

## مشروع منفصل مستقبلًا — ESP32 | Separate Future Project — ESP32

- [ ] **العربية:** تحديد دور اللوحة ونموذج التهديد.  
  **English:** Define the board's role and threat model.
- [ ] **العربية:** تأمين الاتصال وتحديث Firmware.  
  **English:** Secure communication and firmware updates.
- [ ] **العربية:** توضيح حدود DNS وDoH وDoT.  
  **English:** Document DNS, DoH, and DoT limitations.
