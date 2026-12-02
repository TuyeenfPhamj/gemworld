@echo off
rem GemWorld - nap file SQL day du (database\ban-giao\gemworld-day-du.sql) vao SQL Server tren may nay.
rem Dich: chuoi ket noi "GemWorld" trong src\GemWorld.Web\ConnectionStrings.config (cung cau hinh voi website).
rem Khong xoa, khong ghi de database dang co du lieu. Chi tiet: scripts\nap-csdl.ps1, database\README.md.
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\nap-csdl.ps1" %*
set "KETQUA=%ERRORLEVEL%"
if "%~1"=="" pause
exit /b %KETQUA%
