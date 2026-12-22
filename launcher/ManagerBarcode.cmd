@echo off
setlocal
title Manager Barcode
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0updater.ps1" %*
if errorlevel 1 (
  echo.
  echo The program did not start. Please send this file: "%~dp0logs\update.log"
  pause
)
