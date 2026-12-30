# Functional tests for signal.ps1 with a fake game folder and a mocked HoYoverse.
# Usage: pwsh -NoProfile -File tests/test_signal.ps1
$script = Join-Path $PSScriptRoot '..' 'signal.ps1'
$work = Join-Path ([IO.Path]::GetTempPath()) ([IO.Path]::GetRandomFileName())
$cacheDir = Join-Path $work 'webCaches' '2.0.0.1' 'Cache' 'Cache_Data'
New-Item -ItemType Directory -Path $cacheDir -Force | Out-Null
$cache = Join-Path $cacheDir 'data_2'

$api = 'https://public-operation-nap-sg.hoyoverse.com/common/gacha_record/api/getGachaLog'
function Url($key, $base = $api) {
    "$($base)?authkey_ver=1&sign_type=2&authkey=$key&lang=en&game_biz=nap_global&extra=drop_me"
}
function Write-Cache($urls) {
    [IO.File]::WriteAllText($cache, (($urls | ForEach-Object { "junk1/0/$_`0trailing" }) -join ''))
}

$global:requested = @()
function Invoke-RestMethod {
    param($Uri, $TimeoutSec, $MaximumRedirection)
    $global:requested += "$Uri"
    [pscustomobject]@{ retcode = if ("$Uri" -match 'VALIDKEY') { 0 } else { -101 } }
}
function Set-Clipboard { param($Value) }

$failed = 0
function Check($name, $ok) {
    if ($ok) { "  ok   $name" } else { "  FAIL $name"; $script:failed++ }
}

Write-Cache @((Url 'VALIDKEY'), (Url 'EXPIREDKEY'), (Url 'EVILKEY' 'https://hoyoverse.com.evil.example/getGachaLog'),
    (Url 'EVILKEY' 'http://public-operation-nap-sg.hoyoverse.com/getGachaLog'))
$out = & $script -GamePath $work 6>$null
Check 'prints the cleaned working link' ($out -ceq "$($api)?authkey_ver=1&sign_type=2&authkey=VALIDKEY&game_biz=nap_global&lang=en")
Check 'tries newest first' ($global:requested[0] -match 'EXPIREDKEY')
Check 'never requests untrusted URLs' (-not ($global:requested -match 'EVILKEY'))

Write-Cache @((Url 'EXPIREDKEY'))
$out = & $script -GamePath $work 6>&1
Check 'explains an expired link' ("$out" -match 'No working link')

$out = & $script -GamePath (Join-Path $work 'nope') 6>&1
Check 'explains a wrong folder' ("$out" -match 'Game folder not found')

Remove-Item -LiteralPath $work -Recurse -Force
if ($failed) { exit 1 }
'All PowerShell tests passed.'
