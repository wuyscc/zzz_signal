# Prints your Zenless Zone Zero Signal Search history link (Windows).
# It reads the game's log and web cache, and asks HoYoverse whether the link still works.
# It changes nothing on disk and sends the link nowhere else.
#
# Usage: irm https://your-site/signal.ps1 | iex
#        .\signal.ps1 -GamePath "D:\Games\ZenlessZoneZero Game"
param([string]$GamePath)

& {
    param([string]$GamePath)
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'

    function Find-DataFolder {
        if ($GamePath) {
            foreach ($path in @($GamePath, (Join-Path $GamePath 'ZenlessZoneZero_Data'))) {
                if (Test-Path -LiteralPath (Join-Path $path 'webCaches')) { return $path }
            }
            return $null
        }
        # The game writes its install folder into Player.log.
        $logs = Join-Path $env:USERPROFILE 'AppData\LocalLow\miHoYo\ZenlessZoneZero'
        foreach ($name in 'Player.log', 'Player-prev.log') {
            $log = Join-Path $logs $name
            if (-not (Test-Path -LiteralPath $log)) { continue }
            $match = Select-String -LiteralPath $log -Pattern '([A-Za-z]:[\\/][^\r\n]*?ZenlessZoneZero_Data)' |
                Select-Object -First 1
            if ($match) { return $match.Matches[0].Groups[1].Value }
        }
        return $null
    }

    $data = Find-DataFolder
    if (-not $data) {
        Write-Host 'Game folder not found. Start the game once, or pass -GamePath.' -ForegroundColor Red
        return
    }

    $cache = Get-ChildItem -Path (Join-Path $data 'webCaches') -Recurse -Filter data_2 -File |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $cache) {
        Write-Host 'No web cache. Open Signal Search history in game first.' -ForegroundColor Red
        return
    }

    # The game holds the file open, so it must be opened with shared access.
    $stream = [System.IO.File]::Open($cache.FullName, 'Open', 'Read', 'ReadWrite')
    try { $text = (New-Object System.IO.StreamReader($stream)).ReadToEnd() }
    finally { $stream.Dispose() }

    # Only HoYoverse hosts over HTTPS are ever considered.
    $pattern = 'https://[a-z0-9-]+(\.[a-z0-9-]+)*\.(hoyoverse|mihoyo)\.com/[^\x00-\x20"]*getGachaLog(V[0-9]+)?\?[^\x00-\x20"]*'
    $links = @([regex]::Matches($text, $pattern) | ForEach-Object { $_.Value })
    [array]::Reverse($links)

    foreach ($link in ($links | Select-Object -Unique -First 10)) {
        try { $result = Invoke-RestMethod -Uri $link -TimeoutSec 15 -MaximumRedirection 0 }
        catch { continue }
        if ($result.retcode -ne 0) { continue }

        $uri = [uri]$link
        $keep = $uri.Query.TrimStart('?').Split('&') |
            Where-Object { $_ -match '^(authkey|authkey_ver|sign_type|game_biz)=' }
        $clean = "https://$($uri.Host)$($uri.AbsolutePath)?$($keep -join '&')&lang=en"
        Write-Output $clean
        try {
            Set-Clipboard -Value $clean
            Write-Host 'Copied to the clipboard. Do not share it.' -ForegroundColor Green
        }
        catch { Write-Host 'Copy the line above. Do not share it.' }
        return
    }
    Write-Host 'No working link. Open Signal Search history in game, then run this again.' -ForegroundColor Red
} $GamePath
