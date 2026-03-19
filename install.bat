@echo off
rem Simple batch wrapper that invokes PowerShell script

powershell -ExecutionPolicy Bypass -NoProfile -File "%~dpn0.ps1" %*