# Flutter Release Build Cleaner - Run before every release build
Write-Host "Stopping Gradle daemons..." -ForegroundColor Cyan
Set-Location android
.\gradlew --stop
Set-Location ..

Write-Host "Removing stale caches..." -ForegroundColor Cyan
if (Test-Path build)         { Remove-Item -Recurse -Force build }
if (Test-Path .gradle)       { Remove-Item -Recurse -Force .gradle }
if (Test-Path android\.gradle) { Remove-Item -Recurse -Force android\.gradle }

Write-Host "Running flutter clean..." -ForegroundColor Cyan
flutter clean

Write-Host "Resolving dependencies..." -ForegroundColor Cyan
flutter pub get

Write-Host "Building release APK..." -ForegroundColor Cyan
flutter build apk --release

Write-Host "`nDone! APK is at: build\app\outputs\flutter-apk\app-release.apk" -ForegroundColor Green