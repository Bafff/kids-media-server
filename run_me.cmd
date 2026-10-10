@echo off
:: Batch script to elevate privileges and bypass execution policy
NET SESSION >nul 2>&1
if %errorLevel% == 0 (
    echo Administrative privileges confirmed.
    PowerShell -NoProfile -ExecutionPolicy Bypass -File "%~dp0windows_setup.ps1"
) else (
    echo Requesting administrative privileges...
    PowerShell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process cmd -ArgumentList '/c', '\"%~dp0run_me.cmd\"' -Verb RunAs"
)
