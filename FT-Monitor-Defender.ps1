# ملف توافق قديم | Legacy compatibility launcher
# الاسم الرسمي: MMO — Mono Monitor Defender
# Official name: MMO — Mono Monitor Defender
# هذا الملف يشغّل نقطة الدخول الجديدة MMO.ps1 للمحافظة على التوافق مع المسارات القديمة.
# This file launches the new MMO.ps1 entry point to preserve compatibility with older references.

$entryPoint = Join-Path $PSScriptRoot 'MMO.ps1'
if (-not (Test-Path -LiteralPath $entryPoint)) {
    Write-Error 'لم يتم العثور على MMO.ps1. / MMO.ps1 was not found.'
    exit 1
}

& $entryPoint @args
exit $LASTEXITCODE
