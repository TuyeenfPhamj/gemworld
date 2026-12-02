@echo off
rem GemWorld - chay website tren may nay bang mot lenh (nhap dup file nay).
rem Lan dau: tao/sua src\GemWorld.Web\ConnectionStrings.config, nap database tu database\ban-giao\gemworld-day-du.sql,
rem hoi cai tac vu don don qua han, chay IIS Express o http://localhost:8089/ va mo trinh duyet.
rem Cac lan sau: dung luon database da co, chi chay website. Chi tiet: scripts\chay-gemworld.ps1, README.md.
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\chay-gemworld.ps1" %*
set "KETQUA=%ERRORLEVEL%"
if not "%KETQUA%"=="0" pause
exit /b %KETQUA%
