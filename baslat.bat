@echo off
title Muzik Oneri Sistemi
cd /d "%~dp0"

echo.
echo  Muzik Oneri Sistemi baslatiliyor...
echo.

where py >nul 2>nul
if errorlevel 1 (
    echo  [HATA] Python bulunamadi.
    echo  python.org adresinden Python kurun. Kurarken "Add Python to PATH" kutusunu isaretleyin.
    echo.
    pause
    exit /b 1
)

echo  [1/3] Gerekli paketler kontrol ediliyor...
py -m pip install -q --disable-pip-version-check -r api\requirements.txt
if errorlevel 1 (
    echo  [HATA] Paketler kurulamadi. Internet baglantisini kontrol edin.
    echo.
    pause
    exit /b 1
)

echo  [2/3] Tarayici birkac saniye icinde acilacak...
start "" /min cmd /c "timeout /t 4 >nul & start http://127.0.0.1:8000"

echo  [3/3] Sunucu calisiyor: http://127.0.0.1:8000
echo.
echo  Bu pencere acik kaldigi surece arayuz calisir.
echo  Kapatmak icin bu pencereyi kapatin.
echo.
py -m uvicorn api.main:app --host 127.0.0.1 --port 8000

echo.
echo  Sunucu durdu. Yukaridaki hata mesajini kontrol edin.
echo  Port 8000 kullaniliyorsa baska bir sunucu acik olabilir.
pause
