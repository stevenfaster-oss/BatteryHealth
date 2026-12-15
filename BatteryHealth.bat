@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Battery Health Tool
set "VERSION=2.0"
set "SELF=%~f0"
set "SELFDIR=%~dp0"
set "BH_SELF=%~f0"
set "LOGFILE=%~dp0battery_log.csv"
set "BAR_W=40"

:: ============================================================
::  INIT: ANSI colors, bar characters, battery status names
:: ============================================================
set "ESC="
for /F "tokens=1,2 delims=#" %%a in ('"prompt #$H#$E# & echo on & for %%b in (1) do rem"') do set "ESC=%%b"

set "cRst=" & set "cRed=" & set "cGrn=" & set "cYel=" & set "cCyn=" & set "cWht=" & set "cDim="
set "bgRed=" & set "bgGrn=" & set "bgYel=" & set "bgGry="
set "fillch= " & set "emptych= "
if defined ESC (
    set "cRst=%ESC%[0m"
    set "cRed=%ESC%[91m"
    set "cGrn=%ESC%[92m"
    set "cYel=%ESC%[93m"
    set "cCyn=%ESC%[96m"
    set "cWht=%ESC%[97m"
    set "cDim=%ESC%[90m"
    set "bgRed=%ESC%[101m"
    set "bgGrn=%ESC%[102m"
    set "bgYel=%ESC%[103m"
    set "bgGry=%ESC%[100m"
) else (
    set "fillch=#" & set "emptych=-"
)

set "bs.1=Discharging"
set "bs.2=On AC power"
set "bs.3=Fully charged"
set "bs.4=Low"
set "bs.5=Critical"
set "bs.6=Charging"
set "bs.7=Charging - high"
set "bs.8=Charging - low"
set "bs.9=Charging - critical"
set "bs.11=Partially charged"

:: ============================================================
::  MAIN MENU
:: ============================================================
:menu
cls
call :header
echo   %cWht%MAIN MENU%cRst%
echo.
echo   %cCyn%[1]%cRst%  Auto-detect battery health   %cDim%- reads values from Windows%cRst%
echo   %cCyn%[2]%cRst%  Enter capacities manually
echo   %cCyn%[3]%cRst%  Generate full Windows battery report %cDim%- HTML%cRst%
echo   %cCyn%[4]%cRst%  Live battery status
echo   %cCyn%[5]%cRst%  History and trend
echo   %cCyn%[6]%cRst%  Battery care tips
echo   %cCyn%[0]%cRst%  Exit
echo.
choice /c 1234560 /n /m "  Select an option: "
set "sel=%errorlevel%"
if "%sel%"=="1" call :auto
if "%sel%"=="2" call :manual
if "%sel%"=="3" call :report
if "%sel%"=="4" call :live
if "%sel%"=="5" call :history
if "%sel%"=="6" call :tips
if "%sel%"=="7" goto :quit
goto :menu

:quit
cls
echo.
echo   Goodbye.
echo.
timeout /t 1 >nul
exit /b 0

:: ============================================================
::  HEADER
:: ============================================================
:header
echo %cCyn%============================================================%cRst%
echo %cWht%   BATTERY HEALTH TOOL  v%VERSION%%cRst%
echo %cCyn%============================================================%cRst%
echo.
exit /b

:wait
echo.
echo   %cDim%Press any key to go back...%cRst%
pause >nul
exit /b

:: ============================================================
::  1) AUTO-DETECT
:: ============================================================
:auto
cls & call :header
echo   Reading battery data from Windows, please wait...
echo   %cDim%This can take a few seconds.%cRst%
set "DESIGN=" & set "FULL=" & set "CYCLES=0" & set "REASON="
for /f "usebackq tokens=1-4 delims=," %%a in (`powershell -NoProfile -Command "$s=[IO.File]::ReadAllText($env:BH_SELF);iex ($s.Substring($s.IndexOf('#PS'+'-BEGIN')))"`) do (
    if "%%a"=="OK" (
        set "DESIGN=%%b"
        set "FULL=%%c"
        set "CYCLES=%%d"
    )
    if "%%a"=="ERR" set "REASON=%%b"
)
if not defined DESIGN (
    echo.
    echo   %cRed%Could not read battery data automatically.%cRst%
    if defined REASON echo   Reason: !REASON!
    echo   This PC may have no battery, or Windows does not report it.
    echo   You can still enter the values manually.
    echo.
    choice /c YN /n /m "  Enter the values manually instead? [Y/N]: "
    if errorlevel 2 exit /b
    call :manual
    exit /b
)
call :calc
exit /b

:: ============================================================
::  2) MANUAL INPUT
:: ============================================================
:manual
cls & call :header
echo   Find these values in the Windows battery report (option 3).
echo   Type them with or without commas, e.g.  47,000  or  47000 mWh
echo   %cDim%Leave empty and press Enter to cancel.%cRst%
echo.
call :ask "  Design Capacity      (mWh): " DESIGN || exit /b
call :ask "  Full Charge Capacity (mWh): " FULL || exit /b
set "CYCLES=0"
call :calc
exit /b

:ask
set "_in="
set /p "_in=%~1"
if not defined _in exit /b 1
set "_in=!_in:"=!"
set "_in=!_in:,=!"
set "_in=!_in: =!"
set "_in=!_in:mWh=!"
if not defined _in goto :ask_bad
set "_bad="
for /f "delims=0123456789" %%x in ("!_in!") do set "_bad=1"
if defined _bad goto :ask_bad
if not "!_in:~9!"=="" goto :ask_bad
set "_t="
for /f "tokens=* delims=0" %%z in ("!_in!") do set "_t=%%z"
if not defined _t goto :ask_bad
set "%~2=!_t!"
exit /b 0
:ask_bad
echo   %cRed%Invalid number.%cRst% Use digits only, for example 47000.
goto :ask

:: ============================================================
::  CALCULATE + SHOW RESULT
:: ============================================================
:calc
:: sanity check: values swapped or nonsense?
set /a "_ratio=FULL/DESIGN"
if !_ratio! geq 2 (
    echo.
    echo   %cRed%Full charge capacity is far larger than design capacity.%cRst%
    echo   Did you swap the two values?
    call :wait
    exit /b
)

:: scale down huge numbers to avoid 32-bit overflow in set /a
set /a "_d=DESIGN, _f=FULL"
:calc_scale
if !_d! gtr 200000 (set /a "_d/=10, _f/=10" & goto :calc_scale)
if !_f! gtr 200000 (set /a "_d/=10, _f/=10" & goto :calc_scale)

:: health with two decimals (value x 100)
set /a "h100=_f*10000/_d"
set /a "h_int=h100/100, h_dec=h100%%100"
set "h_dec=0!h_dec!" & set "h_dec=!h_dec:~-2!"

:: wear level
set /a "w100=10000-h100"
if !w100! lss 0 set "w100=0"
set /a "w_int=w100/100, w_dec=w100%%100"
set "w_dec=0!w_dec!" & set "w_dec=!w_dec:~-2!"

:: capacity lost in mWh
set /a "lost=DESIGN-FULL"
if !lost! lss 0 set "lost=0"

:: runtime example (5 hours when new)
set /a "rt=300*h100/10000"
set /a "rt_h=rt/60, rt_m=rt%%60"
set "rt_m=0!rt_m!" & set "rt_m=!rt_m:~-2!"

:: cycles text
if "!CYCLES!"=="0" (set "cyc=N/A") else set "cyc=!CYCLES!"

:: status
if !h100! geq 9000 (
    set "status=EXCELLENT" & set "sCol=!cGrn!" & set "sBg=!bgGrn!"
    set "advice=Your battery is in excellent condition. No action needed."
) else if !h100! geq 8000 (
    set "status=GOOD" & set "sCol=!cGrn!" & set "sBg=!bgGrn!"
    set "advice=Your battery is healthy. Keep avoiding heat and deep discharges."
) else if !h100! geq 6000 (
    set "status=MODERATE" & set "sCol=!cYel!" & set "sBg=!bgYel!"
    set "advice=Noticeable wear. Avoid heat and long periods at 100 percent charge."
) else if !h100! geq 3500 (
    set "status=POOR" & set "sCol=!cRed!" & set "sBg=!bgRed!"
    set "advice=Heavily worn. Expect short runtime - plan to replace it soon."
) else (
    set "status=BAD" & set "sCol=!cRed!" & set "sBg=!bgRed!"
    set "advice=End of life. Replacing the battery is strongly recommended."
)

cls & call :header
echo   %cWht%RESULT%cRst%
echo   %cDim%------------------------------------------------------------%cRst%
echo.
echo   Design capacity       :  %cWht%!DESIGN! mWh%cRst%
echo   Full charge capacity  :  %cWht%!FULL! mWh%cRst%
echo   Capacity lost         :  !lost! mWh  (!w_int!.!w_dec!%%)
echo   Charge cycles         :  !cyc!
echo.
echo   Battery health        :  !sCol!!h_int!.!h_dec!%%!cRst!
echo   Status                :  !sCol!!status!!cRst!
echo.
call :drawbar !h_int!
echo.
echo   !advice!
echo.
echo   %cDim%Example: a battery that lasted 5 h when new lasts about !rt_h! h !rt_m! min now.%cRst%
echo.
choice /c YN /n /m "  Save this result to history? [Y/N]: "
if errorlevel 2 exit /b
call :savelog
echo   %cGrn%Saved%cRst% to: %LOGFILE%
call :wait
exit /b

:savelog
set "NOW="
for /f "usebackq delims=" %%t in (`powershell -NoProfile -Command "Get-Date -Format 'yyyy-MM-dd HH:mm'"`) do set "NOW=%%t"
if not defined NOW set "NOW=%date% %time:~0,5%"
set "NOW=!NOW:,=!"
if not exist "%LOGFILE%" >"%LOGFILE%" echo DateTime,Design_mWh,Full_mWh,Health_percent,Status,Cycles
>>"%LOGFILE%" echo !NOW!,!DESIGN!,!FULL!,!h_int!.!h_dec!,!status!,!CYCLES!
exit /b

:: ============================================================
::  PROGRESS BAR  (call :drawbar PERCENT)  uses sBg for the color
:: ============================================================
:drawbar
set "pc=%~1"
if !pc! gtr 100 set "pc=100"
if !pc! lss 0 set "pc=0"
set /a "on=pc*BAR_W/100, off=BAR_W-on"
set "b1=" & set "b2="
for /l %%i in (1,1,!on!) do set "b1=!b1!!fillch!"
for /l %%i in (1,1,!off!) do set "b2=!b2!!emptych!"
echo   !sBg!!b1!!bgGry!!b2!!cRst! !pc!%%
exit /b

:: ============================================================
::  3) WINDOWS BATTERY REPORT (HTML)
:: ============================================================
:report
cls & call :header
echo   Generating the official Windows battery report...
set "REPORT=%SELFDIR%battery-report.html"
if exist "!REPORT!" del "!REPORT!" >nul 2>&1
powercfg /batteryreport /output "!REPORT!" >nul 2>&1
if not exist "!REPORT!" (
    set "REPORT=%TEMP%\battery-report.html"
    powercfg /batteryreport /output "!REPORT!" >nul 2>&1
)
if exist "!REPORT!" (
    echo   %cGrn%Done.%cRst% Opening: !REPORT!
    start "" "!REPORT!"
    echo.
    echo   Tip: see "Installed batteries" in the report for the
    echo   Design capacity and Full charge capacity values.
) else (
    echo   %cRed%Failed to create the report.%cRst% This PC may not have a battery.
)
call :wait
exit /b

:: ============================================================
::  4) LIVE STATUS
:: ============================================================
:live
cls & call :header
echo   Reading live battery status...
set "CH=" & set "ST=" & set "RT="
for /f "usebackq tokens=1-3 delims=," %%a in (`powershell -NoProfile -Command "$b=@(Get-CimInstance Win32_Battery)[0];if($b){Write-Output ('{0},{1},{2}' -f [int]$b.EstimatedChargeRemaining,[int]$b.BatteryStatus,[int64]$b.EstimatedRunTime)}"`) do (
    set "CH=%%a"
    set "ST=%%b"
    set "RT=%%c"
)
if not defined CH (
    echo.
    echo   %cRed%No battery detected.%cRst%
    call :wait
    exit /b
)
set "stxt=!bs.%ST%!"
if not defined stxt set "stxt=Unknown"
set "rt_txt=n/a"
if !RT! gtr 0 if !RT! lss 71582788 (
    set /a "lv_h=RT/60, lv_m=RT%%60"
    set "lv_m=0!lv_m!"
    set "rt_txt=!lv_h! h !lv_m:~-2! min"
)
if !CH! geq 50 (
    set "sBg=!bgGrn!"
) else if !CH! geq 20 (
    set "sBg=!bgYel!"
) else (
    set "sBg=!bgRed!"
)
cls & call :header
echo   %cWht%LIVE BATTERY STATUS%cRst%
echo   %cDim%------------------------------------------------------------%cRst%
echo.
echo   Charge level      :  %cWht%!CH!%%!cRst!
echo   State             :  %cWht%!stxt!%cRst%
echo   Estimated runtime :  !rt_txt!
echo.
call :drawbar !CH!
call :wait
exit /b

:: ============================================================
::  5) HISTORY AND TREND
:: ============================================================
:history
cls & call :header
if not exist "%LOGFILE%" (
    echo   No history yet. Run a check and choose Save to start tracking.
    call :wait
    exit /b
)
echo   %cWht%SAVED MEASUREMENTS%cRst%
echo   %cDim%%LOGFILE%%cRst%
echo.
echo   Date/Time         Design      Full        Health    Status
echo   %cDim%------------------------------------------------------------%cRst%
set "n=0" & set "first=" & set "last="
for /f "usebackq skip=1 tokens=1-5 delims=," %%a in ("%LOGFILE%") do (
    set /a n+=1
    set "c1=%%a                    " & set "c1=!c1:~0,16!"
    set "c2=%%b          " & set "c2=!c2:~0,10!"
    set "c3=%%c          " & set "c3=!c3:~0,10!"
    set "c4=%%d%%         " & set "c4=!c4:~0,9!"
    echo   !c1!  !c2!  !c3!  !c4! %%e
    for /f "tokens=1,2 delims=." %%p in ("%%d") do set /a "hv=%%p*100+1%%q-100"
    if not defined first set "first=!hv!"
    set "last=!hv!"
)
echo.
if !n! equ 0 (
    echo   No records yet.
) else (
    echo   Records: !n!
)
if !n! geq 2 (
    set /a "diff=last-first"
    set "sign=+"
    set "dCol=!cGrn!"
    if !diff! lss 0 (
        set "sign=-"
        set "dCol=!cRed!"
        set /a "diff=-diff"
    )
    set /a "d_int=diff/100, d_dec=diff%%100"
    set "d_dec=0!d_dec!" & set "d_dec=!d_dec:~-2!"
    echo   Change since first record: !dCol!!sign!!d_int!.!d_dec!%%!cRst!
)
echo.
choice /c BC /n /m "  [B] Back to menu    [C] Clear history: "
if errorlevel 2 (
    choice /c YN /n /m "  Delete all saved records? [Y/N]: "
    if not errorlevel 2 del "%LOGFILE%" >nul 2>&1
)
exit /b

:: ============================================================
::  6) TIPS
:: ============================================================
:tips
cls & call :header
echo   %cWht%BATTERY CARE TIPS%cRst%
echo   %cDim%------------------------------------------------------------%cRst%
echo.
echo   %cGrn%+%cRst% Keep the charge between 20 and 80 percent for daily use.
echo   %cGrn%+%cRst% Avoid heat: no laptop on a bed, sofa or in a hot car.
echo   %cGrn%+%cRst% Avoid draining to 0 percent. Deep discharges stress the cells.
echo   %cGrn%+%cRst% Do not leave it at 100 percent on AC for weeks. If your laptop
echo       has a charge limit option (BIOS or vendor app), set it to 80 percent.
echo   %cGrn%+%cRst% Lower screen brightness and use Battery Saver to reduce cycles.
echo   %cGrn%+%cRst% For long storage, keep it around 50 percent in a cool place.
echo   %cGrn%+%cRst% Use the original or a certified charger.
echo   %cGrn%+%cRst% Replace the battery when health drops below about 60 percent.
call :wait
exit /b

exit /b

:: ============================================================
::  EMBEDDED POWERSHELL - read by option 1, never run by cmd.
::  Everything below this line is ignored by the batch engine.
:: ============================================================
#PS-BEGIN
$ErrorActionPreference = 'SilentlyContinue'
$d = [int64]0; $f = [int64]0; $c = [int64]0
$reason = ''

# Method 1: powercfg XML report (works without Administrator rights)
try {
    $p = Join-Path $env:TEMP 'bhtool-report.xml'
    if (Test-Path $p) { Remove-Item $p -Force }
    $out = (powercfg /batteryreport /xml /output $p 2>&1 | Out-String).Trim()
    if (Test-Path $p) {
        $x = New-Object System.Xml.XmlDocument
        $x.Load($p)
        foreach ($b in @($x.BatteryReport.Batteries.Battery)) {
            if ($b -eq $null) { continue }
            $d += [int64]('0' + ([string]$b.DesignCapacity -replace '\D', ''))
            $f += [int64]('0' + ([string]$b.FullChargeCapacity -replace '\D', ''))
            $cc = [int64]('0' + ([string]$b.CycleCount -replace '\D', ''))
            if ($cc -gt $c) { $c = $cc }
        }
        Remove-Item $p -Force
    } else {
        $reason = ($out -split '\r?\n')[0]
    }
} catch { $reason = $_.Exception.Message }

# Method 2: WMI (may need Administrator on some systems)
if ($d -le 0 -or $f -le 0) {
    $d = [int64]0; $f = [int64]0; $c = [int64]0
    try {
        $d = [int64]@(Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction Stop)[0].DesignedCapacity
        $f = [int64]@(Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction Stop)[0].FullChargedCapacity
        $c = [int64]@(Get-CimInstance -Namespace root\wmi -ClassName BatteryCycleCount -ErrorAction SilentlyContinue)[0].CycleCount
    } catch {
        if (-not $reason) { $reason = $_.Exception.Message }
    }
}

if ($d -gt 0 -and $f -gt 0) {
    Write-Output ('OK,{0},{1},{2}' -f $d, $f, $c)
} else {
    if (-not $reason) { $reason = 'Windows returned no battery data' }
    $reason = $reason -replace '[^\x20-\x7E]', '' -replace '[,"!%^&|<>]', ' '
    Write-Output ('ERR,' + $reason)
}
