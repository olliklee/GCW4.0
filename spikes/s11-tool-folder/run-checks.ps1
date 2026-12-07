# Spike S-11: alle PrÃ¼fbefehle, Ausgabe nach checks.log (je Befehl letzte Zeilen + Exitcode)
$ErrorActionPreference = 'Continue'
$env:PATH = "$env:USERPROFILE\dev\flutter\bin;$env:PATH"; $env:CI = 'true'; $env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
$root = $PSScriptRoot
$log = Join-Path $root 'checks.log'
Set-Content $log "S-11 checks $(Get-Date -Format s)"
function Check([string]$dir, [string]$cmd, [int]$n = 6) {
  Push-Location (Join-Path $root $dir)
  $out = cmd /c "$cmd 2>&1"
  $code = $LASTEXITCODE
  Pop-Location
  Add-Content $log "`n### [$dir] $cmd  -> exit $code"
  $out | Select-Object -Last $n | ForEach-Object { Add-Content $log ("    " + $_) }
}
$exe = Join-Path $env:TEMP 's11_server.exe'
$groups = $args
if (-not $groups -or $groups -contains 'v1') {
  Check '.' 'dart analyze core'
  Check '.' 'dart analyze server'
  Check '.' 'dart analyze tools'
  Check '.' 'dart run server/bin/server.dart'
  Check '.' "dart compile exe server/bin/server.dart -o $exe" 3
  Check '.' 'dart test tools/rot13/test/rot13_test.dart' 3
  Check 'app' 'flutter analyze' 6
  Check 'app' 'flutter test' 8
  Check '.' 'dart format --output=none --set-exit-if-changed tools core' 3
  Check '.' 'dart run arch_test.dart' 6
}
foreach ($v in 'v3', 'v6', 'v5') {
  if (-not $groups -or $groups -contains $v) {
    Check $v 'dart pub get' 3
    Check $v 'dart analyze tools' 4
    Check $v 'dart run server/bin/server.dart' 4
    Check $v "dart compile exe server/bin/server.dart -o $exe" 4
    Check $v 'dart analyze app' 4
  }
}
if (-not $groups -or $groups -contains 'v5x') { Check 'v5/app' 'flutter test' 6; Check 'v5' 'dart run ../arch_test.dart .' 3 }
Remove-Item $exe -ErrorAction SilentlyContinue

