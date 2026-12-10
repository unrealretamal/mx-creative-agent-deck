# Downloads official high-resolution PNG logos (up to 128px) for AI coding agents,
# developer tools, productivity apps, and gaming/World of Warcraft web utilities.
param(
    [string]$OutDir = (Join-Path (Split-Path -Parent $PSScriptRoot) '.cache\logos')
)

$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$WebLogos = [ordered]@{
    # AI & Dev
    'claude'       = 'https://www.google.com/s2/favicons?domain=claude.ai&sz=128'
    'codex'        = 'https://www.google.com/s2/favicons?domain=openai.com&sz=128'
    'cursor'       = 'https://www.google.com/s2/favicons?domain=cursor.com&sz=128'
    'opencode'     = 'https://www.google.com/s2/favicons?domain=opencode.ai&sz=128'
    'grok'         = 'https://www.google.com/s2/favicons?domain=grok.com&sz=128'
    'github'       = 'https://www.google.com/s2/favicons?domain=github.com&sz=128'
    'git'          = 'https://www.google.com/s2/favicons?domain=git-scm.com&sz=128'
    # Productivity
    'firefox'      = 'https://www.google.com/s2/favicons?domain=firefox.com&sz=128'
    'notion'       = 'https://www.google.com/s2/favicons?domain=notion.so&sz=128'
    'obsidian'     = 'https://www.google.com/s2/favicons?domain=obsidian.md&sz=128'
    'granola'      = 'https://www.google.com/s2/favicons?domain=granola.ai&sz=128'
    'gmail'        = 'https://www.google.com/s2/favicons?domain=mail.google.com&sz=128'
    'spotify'      = 'https://www.google.com/s2/favicons?domain=open.spotify.com&sz=128'
    'youtube'      = 'https://www.google.com/s2/favicons?domain=youtube.com&sz=128'
    # Gaming & World of Warcraft
    'discord'      = 'https://www.google.com/s2/favicons?domain=discord.com&sz=128'
    'battlenet'    = 'https://www.google.com/s2/favicons?domain=battle.net&sz=128'
    'curseforge'   = 'https://www.google.com/s2/favicons?domain=curseforge.com&sz=128'
    'razer'        = 'https://www.google.com/s2/favicons?domain=razer.com&sz=128'
    'nvidia'       = 'https://www.google.com/s2/favicons?domain=nvidia.com&sz=128'
    'wowhead'      = 'https://www.google.com/s2/favicons?domain=wowhead.com&sz=128'
    'raiderio'     = 'https://www.google.com/s2/favicons?domain=raider.io&sz=128'
    'warcraftlogs' = 'https://www.google.com/s2/favicons?domain=warcraftlogs.com&sz=128'
    'murlok'       = 'https://www.google.com/s2/favicons?domain=murlok.io&sz=128'
    'raidbots'     = 'https://www.google.com/s2/favicons?domain=raidbots.com&sz=128'
}

foreach ($k in $WebLogos.Keys) {
    $dst = Join-Path $OutDir "$k.png"
    try {
        Invoke-WebRequest -Uri $WebLogos[$k] -OutFile $dst -UseBasicParsing -TimeoutSec 15
        if ((Test-Path $dst) -and ((Get-Item $dst).Length -gt 100)) {
            $img = [System.Drawing.Image]::FromFile($dst)
            $w = $img.Width; $h = $img.Height
            $img.Dispose()
            Write-Host ("  ok  {0,-16} ({1}x{2}, {3} bytes)" -f "$k.png", $w, $h, (Get-Item $dst).Length)
        } else {
            Write-Host "  skip $k.png (empty)"
        }
    } catch {
        Write-Host "  warn $k.png ($($_.Exception.Message))"
    }
}
