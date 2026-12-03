@echo off
rem CS2 AIM LAB - start
powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0launch.ps1"
if errorlevel 1 pause
