@echo off
setlocal
title HO-HO-GPT - Kurzzeitcode
set "HOHO_HELPER=%~f0"
powershell.exe -NoProfile -Command "$text=Get-Content -LiteralPath $env:HOHO_HELPER -Raw; & ([scriptblock]::Create(($text -split '(?m)^:POWERSHELL\r?$',2)[1]))"
pause
exit /b
:POWERSHELL
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Write-Host 'HO-HO-GPT  |  Lehrkraft  |  OpenAI Realtime' -ForegroundColor Cyan
Write-Host 'Nur auf einem vertrauenswuerdigen PC verwenden.'
Write-Host 'Den Projekt-Key hier eingeben oder einfuegen, dann Enter.'
Write-Host 'Der Key wird nur an api.openai.com gesendet und nicht in eine Datei geschrieben.'
$secret = Read-Host 'OpenAI API-Key (sk-...)' -AsSecureString
$ptr = [IntPtr]::Zero
try {
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secret)
    $key = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr).Trim()
    if ($key -notmatch '^sk-[A-Za-z0-9_-]{12,}$') {
        Write-Host 'Kein gueltiges Schluesselformat. Bitte erneut starten.'
        return
    }
    $body = @{
        expires_after = @{anchor='created_at';seconds=1800}
        session = @{
            type='realtime'
            model='gpt-realtime-mini'
            output_modalities=@('text')
            instructions='Nur kurze deutsche Weihnachtsraetsel fuer Kinder. Keine personenbezogenen Daten erfragen.'
            max_output_tokens=180
        }
    } | ConvertTo-Json -Depth 6 -Compress
    $result = Invoke-RestMethod -Uri 'https://api.openai.com/v1/realtime/client_secrets' -Method Post -Headers @{Authorization="Bearer $key"} -ContentType 'application/json' -Body $body -TimeoutSec 20 -MaximumRedirection 0
    if ($result.value -notmatch '^ek_[a-zA-Z0-9._-]{10,}$') { Write-Host 'Kein verwendbarer Kurzzeitcode erhalten.';return }
    Write-Host 'Kurzzeitcode fuer das Lehrermenue. Innerhalb von 30 Minuten verbinden!' -ForegroundColor Green
    if ($result.expires_at) {
        $until = [DateTimeOffset]::FromUnixTimeSeconds([long]$result.expires_at).ToLocalTime()
        Write-Host ('Verbindung vor {0:HH:mm:ss} Uhr herstellen.' -f $until)
    }
    Write-Host 'Ab Verbindungsaufbau bis zu 60 Minuten KI am Board.'
    Write-Host 'Bis zum Ablauf mehrfach nutzbar. Nicht vor der Klasse zeigen. Nicht per Mail oder Chat versenden.'
    Write-Host $result.value -ForegroundColor Yellow
    Write-Host 'Seite oeffnen, oben rechts Lokal anklicken, Kurzzeitcode einfuegen, KI verbinden.'
    if ((Read-Host 'Nur den Kurzzeitcode in die Zwischenablage kopieren? (j/N)') -eq 'j') {
        Set-Clipboard -Value $result.value
        Write-Host 'Nach dem Einfuegen Zwischenablage und ggf. Verlauf leeren.'
    }
} catch {
    $status = $_.Exception.Response.StatusCode
    Write-Host "Anfrage fehlgeschlagen ($status). Internet, Projekt, Modellfreigabe und Guthaben pruefen." -ForegroundColor Yellow
} finally {
    if ($ptr -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
    $secret.Dispose()
    $key=$null
    $result=$null
}
