@echo off
setlocal enabledelayedexpansion

:: ==========================================
:: GLOBAL PATH VARIABLES
:: ==========================================
set "HWMonitorPath=Q:\002. Bench\hwmonitor_1.58\HWMonitor_x64.exe"
set "CinebenchPath=Q:\002. Bench\Cinebench2024_win_x86_64\Cinebench.exe"
set "FurmarkPath=Q:\002. Bench\FurMark_2.8.2.0\FurMark_win64\furmark.exe"
set "Prime95Path=Q:\002. Bench\NEW prime\prime95.exe"
set "CLEANUP_PATH=Q:\restarttoBIOS.bat"

:: Temp Monitor Variables 
set "OHM_DLL_PATH=E:\OpenHardwareMonitor\OpenHardwareMonitorLib.dll"
set "THRESHOLD_TEMP=100"

:: Strip any accidental quotes from the DLL path
set OHM_DLL_PATH=%OHM_DLL_PATH:"=%

:: IPC (Inter-Process Communication) Files
set "LOCK_FILE=%TEMP%\autobench_run.lock"
set "ABORT_FILE=%TEMP%\autobench_abort.lock"

:: Clean up old files before starting
if exist "%LOCK_FILE%" del "%LOCK_FILE%"
if exist "%ABORT_FILE%" del "%ABORT_FILE%"

:: ==========================================
:: 1. CHECK FOR ADMINISTRATOR PRIVILEGES
:: ==========================================
net session >nul 2>&1
if %errorLevel% neq 0 (
    color 0C
    echo ============================================================
    echo  ERROR: This script MUST be Run as Administrator!
    echo  Hardware monitoring requires Admin rights.
    echo ============================================================
    pause
    exit
)

:: ==========================================
:: 2. SETUP ASYNC BACKGROUND TEMP MONITOR
:: ==========================================
echo active > "%LOCK_FILE%"
set "PS_SCRIPT=%TEMP%\GetTempBg.ps1"

echo $dllPath = '%OHM_DLL_PATH%' > "%PS_SCRIPT%"
echo Unblock-File $dllPath -ErrorAction SilentlyContinue >> "%PS_SCRIPT%"
echo Add-Type -Path $dllPath >> "%PS_SCRIPT%"

:: Inject C# Window API to force HWMonitor to stay on top AND resize
echo $win32 = 'using System; using System.Runtime.InteropServices; public class Win32 { [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter, int X, int Y, int cx, int cy, uint uFlags); }' >> "%PS_SCRIPT%"
echo Add-Type -TypeDefinition $win32 >> "%PS_SCRIPT%"

:: Strict OpenHardwareMonitor syntax
echo $computer = New-Object OpenHardwareMonitor.Hardware.Computer >> "%PS_SCRIPT%"
echo $computer.CPUEnabled = $true >> "%PS_SCRIPT%"
echo $computer.Open() >> "%PS_SCRIPT%"

:: Initialize tracking variables
echo $hasOverheated = $false >> "%PS_SCRIPT%"
echo $hwPinned = $false >> "%PS_SCRIPT%"
echo $cpuMaxTemp = 0 >> "%PS_SCRIPT%"

echo while (Test-Path '%LOCK_FILE%') { >> "%PS_SCRIPT%"
::       ================= PIN & SNAP HWMONITOR =================
echo         if (-not $hwPinned) { >> "%PS_SCRIPT%"
echo             $hwmProcs = Get-Process -Name 'HWMonitor*' -ErrorAction SilentlyContinue >> "%PS_SCRIPT%"
echo             foreach ($p in $hwmProcs) { >> "%PS_SCRIPT%"
echo                 if ($p.MainWindowHandle -ne 0) { >> "%PS_SCRIPT%"
::                   Load screen dimensions to calculate the perfect snap
echo                     Add-Type -AssemblyName System.Windows.Forms >> "%PS_SCRIPT%"
echo                     $screen = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea >> "%PS_SCRIPT%"
::                   Set width to 33%% of the screen, snap to the right edge
echo                     $w = [int]($screen.Width * 0.33) >> "%PS_SCRIPT%"
echo                     $x = $screen.Width - $w >> "%PS_SCRIPT%"
echo                     $y = $screen.Top >> "%PS_SCRIPT%"
echo                     $h = $screen.Height >> "%PS_SCRIPT%"
echo                     $topmost = New-Object IntPtr -ArgumentList -1 >> "%PS_SCRIPT%"
::                   Flag 64 (0x0040) forces the window to show, apply the new size, move it, and pin it topmost
echo                     [Win32]::SetWindowPos($p.MainWindowHandle, $topmost, $x, $y, $w, $h, 64) ^| Out-Null >> "%PS_SCRIPT%"
echo                     $hwPinned = $true >> "%PS_SCRIPT%"
echo                 } >> "%PS_SCRIPT%"
echo             } >> "%PS_SCRIPT%"
echo         } >> "%PS_SCRIPT%"
::       ========================================================

echo     $cpuTemp = $null >> "%PS_SCRIPT%"
echo     foreach ($hw in $computer.Hardware) { >> "%PS_SCRIPT%"
echo         if ($hw.HardwareType -match 'Cpu') { >> "%PS_SCRIPT%"
echo             $hw.Update() >> "%PS_SCRIPT%"
echo             foreach ($s in $hw.Sensors) { >> "%PS_SCRIPT%"
::               Universal Intel/AMD Catch
echo                 if ($s.SensorType -match 'Temperature' -and ($s.Name -match 'Package' -or $s.Name -match 'Core' -or $s.Name -match 'Tctl' -or $s.Name -match 'CPU')) { >> "%PS_SCRIPT%"
echo                     $val = [math]::Round($s.Value, 1) >> "%PS_SCRIPT%"
::                   Store the highest temperature found to ensure safety
echo                     if ($null -eq $cpuTemp -or $val -gt $cpuTemp) { $cpuTemp = $val } >> "%PS_SCRIPT%"
echo                 } >> "%PS_SCRIPT%"
echo             } >> "%PS_SCRIPT%"
echo         } >> "%PS_SCRIPT%"
echo     } >> "%PS_SCRIPT%"
echo     if ($null -ne $cpuTemp) { >> "%PS_SCRIPT%"
::       Update the Max Temp "High Score"
echo         if ($cpuTemp -gt $cpuMaxTemp) { $cpuMaxTemp = $cpuTemp } >> "%PS_SCRIPT%"
::       ================= FAIL-SAFE TRIGGER =================
echo         if ($cpuTemp -ge %THRESHOLD_TEMP% -and -not $hasOverheated) { >> "%PS_SCRIPT%"
echo             $hasOverheated = $true >> "%PS_SCRIPT%"
::           1. Paint window red
echo             cmd.exe /c "color 4F" >> "%PS_SCRIPT%"
::           2. Display Warning
echo             Write-Host "`n==================================================" -ForegroundColor Yellow -BackgroundColor DarkRed >> "%PS_SCRIPT%"
echo             Write-Host "  !!! CRITICAL WARNING: CPU OVERHEATING ($cpuTemp C) !!!" -ForegroundColor Yellow -BackgroundColor DarkRed >> "%PS_SCRIPT%"
echo             Write-Host "  !!! ABORTING ALL BENCHMARKS !!!" -ForegroundColor White -BackgroundColor DarkRed >> "%PS_SCRIPT%"
echo             Write-Host "==================================================`n" -ForegroundColor Yellow -BackgroundColor DarkRed >> "%PS_SCRIPT%"
echo             [System.Console]::Beep(1000, 1000) >> "%PS_SCRIPT%"
::           3. Leave the Abort Note for the main batch script
echo             Set-Content -Path '%ABORT_FILE%' -Value 'ABORT' >> "%PS_SCRIPT%"
::           4. Assassinate running benchmark processes
echo             Stop-Process -Name 'Cinebench', 'furmark', 'prime95' -Force -ErrorAction SilentlyContinue >> "%PS_SCRIPT%"
echo         } >> "%PS_SCRIPT%"
::       =====================================================
::       Update the Window Title Bar with Live and Max Temp
echo         $title = "Autobench | CPU Temp: $cpuTemp C [MAX: $cpuMaxTemp C]" >> "%PS_SCRIPT%"
echo         if ($hasOverheated) { $title += " [WARNING: OVERHEATING!!!]" } >> "%PS_SCRIPT%"
echo         [Console]::Title = $title >> "%PS_SCRIPT%"
echo     } >> "%PS_SCRIPT%"
echo     Start-Sleep -Seconds 2 >> "%PS_SCRIPT%"
echo } >> "%PS_SCRIPT%"
echo $computer.Close() >> "%PS_SCRIPT%"

:: Start the Temp Monitor silently
start /B powershell -NoProfile -ExecutionPolicy Bypass -File "%PS_SCRIPT%"


:: ==========================================
:: 3. START HARDWARE MONITOR
:: ==========================================
echo Starting HWMonitor...
START "" "%HWMonitorPath%" 
echo.

:: ==========================================
:: 4. CINEBENCH THROTTLING TEST (Multi-Core)
:: ==========================================
echo Starting Cinebench Multi-Core Throttling Test...
echo Please wait, this will take at least 10 minutes to complete...

echo ==========================================
echo CINEBENCH 
"%CinebenchPath%" g_CinebenchCpuXTest=true g_CinebenchCpu1Test=false g_CinebenchMinimumTestDuration=600 | findstr /i "CB Points"
echo ==========================================
echo.

:: EMERGENCY CHECKPOINT
if exist "%ABORT_FILE%" goto ABORT_SEQUENCE


:: ==========================================
:: 5. FURMARK STRESS TEST 
:: ==========================================
echo ==========================================
echo  FURMARK STRESS TEST 
echo ==========================================
echo Starting FurMark Demo Test...

SET /A furmarktime=210
"%FurmarkPath%" --demo furmark-vk --benchmark --width 1920 --height 1080 --max-time %furmarktime% --no-score-box

:: EMERGENCY CHECKPOINT
if exist "%ABORT_FILE%" goto ABORT_SEQUENCE

echo FurMark test finished.
echo.
timeout /t 3 /nobreak >nul


:: ==========================================
:: 6. PRIME95 TORTURE TEST
:: ==========================================
echo Starting Prime95 Torture Test...

"%Prime95Path%" -t

:: EMERGENCY CHECKPOINT
if exist "%ABORT_FILE%" goto ABORT_SEQUENCE

echo.
echo ==============================
echo   TESTS COMPLETE
echo ==============================
echo.
goto CLEANUP


:: ==========================================
:: 7. ABORT SEQUENCE
:: ==========================================
:ABORT_SEQUENCE
echo.
echo =======================================================
echo   SEQUENCE TERMINATED EARLY DUE TO THERMAL LIMIT
echo =======================================================
echo.


:: ==========================================
:: 8. CLEANUP & EXIT
:: ==========================================
:CLEANUP
:: Delete the lock file to safely kill the background temperature monitor
if exist "%LOCK_FILE%" del "%LOCK_FILE%"
if exist "%ABORT_FILE%" del "%ABORT_FILE%"

set INPUT=
set /P INPUT=Restart to BIOS Y/N?: %=%
If /I "%INPUT%"=="y" call "%CLEANUP_PATH%"
If /I "%INPUT%"=="n" exit /b