@echo off
rem GemWorld - dat lai mat khau mot tai khoan quan tri ngay tren may chu. Vi du: dat-lai-mat-khau.cmd quanly
chcp 65001 >nul
if "%~1"=="" (
    echo Cach dung: dat-lai-mat-khau.cmd ^<ten dang nhap^>   ^(vd. quanly^)
    set /p "TEN=Ten dang nhap: "
) else (
    set "TEN=%~1"
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\dat-lai-mat-khau.ps1" -TenDangNhap "%TEN%" %2
set "KETQUA=%ERRORLEVEL%"
pause
exit /b %KETQUA%
