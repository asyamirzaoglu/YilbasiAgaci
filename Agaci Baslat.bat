@echo off
rem Yilbasi Agaci: PowerShell penceresi gostermeden baslatir.
start "" conhost.exe --headless powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -STA -File "%~dp0src\Ana.ps1"
