@echo off
rem Chrome starts native hosts on Windows through this wrapper; stdin/stdout pass through to PowerShell.
powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%~dp0b48-open-url.ps1" %*
