param(
  [switch]$Serve
)

$ErrorActionPreference = "Stop"

Write-Host "==> Enable Flutter web"
flutter config --enable-web

Write-Host "==> Ensure web platform files"
flutter create --platforms=web .

Write-Host "==> Install dependencies"
flutter pub get

Write-Host "==> Build web release"
flutter build web --release

Write-Host "Done. Output: build/web"

if ($Serve) {
  Write-Host "==> Serve build/web at http://localhost:8080"
  python -m http.server 8080 --directory build/web
}
