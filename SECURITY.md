# سياسة الأمان | Security Policy

## النطاق | Scope

**العربية:** يستهدف النموذج الأولي Windows 10 وWindows 11، لكن التوافق لم يُعتمد نهائيًا قبل اكتمال الاختبارات.

**English:** The prototype targets Windows 10 and Windows 11, but compatibility has not been fully validated.

## الإبلاغ عن الثغرات | Reporting Vulnerabilities

**العربية:** لا تنشر بيانات اعتماد أو سجلات حساسة أو تفاصيل استغلال في Issue عامة. استخدم الإبلاغ الخاص في GitHub إذا كان متاحًا، أو تواصل مع مالك المستودع بشكل خاص.

**English:** Do not publish credentials, sensitive logs, or exploit details in a public issue. Use GitHub private vulnerability reporting if available, or contact the repository owner privately.

## الاستخدام الآمن | Safe Use

- **العربية:** استخدم الأداة على جهاز تملكه أو لديك تصريح بإدارته.  
  **English:** Use the tool only on systems you own or are authorized to administer.
- **العربية:** راجع الكود قبل تشغيله بصلاحيات Administrator.  
  **English:** Review the code before running it as Administrator.
- **العربية:** اعتبر التنبيهات مؤشرات للفحص لا أحكامًا نهائية.  
  **English:** Treat alerts as investigation leads, not final verdicts.
- **العربية:** لا ترفع الإعدادات أو الرموز السرية أو السجلات الخاصة إلى GitHub.  
  **English:** Never commit configuration, secrets, or private logs to GitHub.
- **العربية:** اختبر التغييرات في جهاز افتراضي تجريبي.  
  **English:** Test changes in a disposable virtual machine.

## حدود الأمان الحالية | Current Security Limitations

**العربية:** الإصدار الحالي أداة مراقبة فقط، ولا يقدم حماية كاملة من الفيروسات أو الفدية أو تحليل الذاكرة أو كشف MITM.

**English:** The current release is monitoring-only and does not provide full antivirus, ransomware protection, memory forensics, or MITM detection.
