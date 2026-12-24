param(
  [string]$DeviceId = "RZGL42EA4AR",
  [string]$EnvFile = "$PSScriptRoot\..\.env.local"
)

if (-not (Test-Path $EnvFile)) {
  Write-Error "Missing $EnvFile. Copy .env.example to .env.local and add SUPABASE_URL and SUPABASE_ANON_KEY."
  exit 1
}

$envMap = @{}
Get-Content $EnvFile | ForEach-Object {
  $line = $_.Trim()
  if ($line -and -not $line.StartsWith("#") -and $line.Contains("=")) {
    $parts = $line.Split("=", 2)
    $envMap[$parts[0].Trim()] = $parts[1].Trim()
  }
}

$supabaseUrl = $envMap["SUPABASE_URL"]
$supabaseKey = $envMap["SUPABASE_ANON_KEY"]

if ([string]::IsNullOrWhiteSpace($supabaseUrl) -or [string]::IsNullOrWhiteSpace($supabaseKey)) {
  Write-Error "SUPABASE_URL and SUPABASE_ANON_KEY must both be set in $EnvFile."
  exit 1
}

$flutterBat = "D:\flutter\flutter\bin\flutter.bat"
if (-not (Test-Path $flutterBat)) {
  $flutterBat = "flutter"
}

Write-Host "Launching KRISHIVEDA on $DeviceId with Supabase config from $EnvFile..."
& $flutterBat run -d $DeviceId `
  "--dart-define=SUPABASE_URL=$supabaseUrl" `
  "--dart-define=SUPABASE_ANON_KEY=$supabaseKey"
