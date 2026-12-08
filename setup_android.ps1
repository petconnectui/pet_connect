# PetConnect - one-time Android setup.
# Run in PowerShell inside the project folder:
#   powershell -ExecutionPolicy Bypass -File .\setup_android.ps1

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

# Remove files left over from the earlier Firebase version.
$old = @("lib\firebase_options.dart", "lib\services\firestore_service.dart", "lib\services\seed_service.dart",
         "lib\core\widgets\placeholder_screen.dart", "firestore.rules", "storage.rules")
foreach ($f in $old) { if (Test-Path $f) { Remove-Item $f } }

Write-Host "1/3  Creating Android, iOS and web folders..." -ForegroundColor Cyan
flutter create . --org io.petconnect --project-name pet_connect --platforms=android,ios,web

Write-Host "2/3  Downloading packages..." -ForegroundColor Cyan
flutter pub get

Write-Host "3/3  Adding permissions and the login deep link to AndroidManifest.xml..." -ForegroundColor Cyan
$manifest = "android\app\src\main\AndroidManifest.xml"
if (-not (Test-Path $manifest)) { Write-Host "No Android folder; skipping manifest."; exit 0 }
$xml = Get-Content $manifest -Raw

if ($xml -notmatch "ACCESS_FINE_LOCATION") {
    $permissions = @"
<uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.CAMERA"/>
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
    <application
"@
    $xml = $xml -replace "<application", $permissions.TrimEnd()
}

if ($xml -notmatch "login-callback") {
    $deepLink = @"
            <!-- Supabase login callback (Google sign-in, email links) -->
            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="io.petconnect.app" android:host="login-callback" />
            </intent-filter>
        </activity>
"@
    # Insert before the first </activity> (MainActivity).
    $index = $xml.IndexOf("</activity>")
    $xml = $xml.Substring(0, $index) + $deepLink.TrimStart() + $xml.Substring($index + "</activity>".Length)
}

Set-Content -Path $manifest -Value $xml -Encoding UTF8

Write-Host ""
Write-Host "Done. Start an emulator or plug in your phone, then run:  flutter run" -ForegroundColor Green
