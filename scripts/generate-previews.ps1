# Composites rendered 90x90 keypad button PNGs into clean 3x3 dark hardware deck preview cards
# for README.md documentation.
param(
    [Parameter(Mandatory=$true)][string]$StageDir,
    [Parameter(Mandatory=$true)][string]$OutDir
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function New-RoundedRectPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

function Render-PlaceholderTile([string]$title, [string]$sub, [string]$accentHex) {
    $bmp = New-Object System.Drawing.Bitmap(90, 90, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
    $g.Clear([System.Drawing.Color]::FromArgb(255, 10, 10, 11))
    $accent = [System.Drawing.ColorTranslator]::FromHtml($accentHex)
    $path = New-RoundedRectPath 3 3 84 84 14
    $bgBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 17, 17, 19))
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(46, 255, 255, 255), 1.4)
    $g.FillPath($bgBrush, $path)
    $g.DrawPath($pen, $path)
    $rail = New-RoundedRectPath 33 82 24 2.6 1.3
    $railB = New-Object System.Drawing.SolidBrush($accent)
    $g.FillPath($railB, $rail)
    $railB.Dispose(); $rail.Dispose()

    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = [System.Drawing.StringAlignment]::Center
    $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
    $f1 = New-Object System.Drawing.Font('Cascadia Mono SemiBold', 10.5, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
    $f2 = New-Object System.Drawing.Font('Segoe UI Variable Display', 10, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
    $b1 = New-Object System.Drawing.SolidBrush($accent)
    $b2 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 247, 248, 248))
    $g.DrawString($title, $f1, $b1, (New-Object System.Drawing.RectangleF(6, 18, 78, 28)), $sf)
    $g.DrawString($sub, $f2, $b2, (New-Object System.Drawing.RectangleF(6, 46, 78, 26)), $sf)
    $b1.Dispose(); $b2.Dispose(); $f1.Dispose(); $f2.Dispose(); $sf.Dispose()
    $pen.Dispose(); $bgBrush.Dispose(); $path.Dispose(); $g.Dispose()
    return $bmp
}

$NativeLabels = @{
    '$DefaultWin___MediaPrevTrack' = @('MEDIA', 'Prev Track', '#43BB8F')
    '$DefaultWin___MediaPlayPause' = @('MEDIA', 'Play/Pause', '#43BB8F')
    '$DefaultWin___MediaNextTrack' = @('MEDIA', 'Next Track', '#43BB8F')
    '$DefaultWin___WindowsScreenshot' = @('WIN', 'Screenshot', '#5BB2D1')
    '$DefaultWin___WindowsExplorer' = @('WIN', 'Explorer', '#F5B74F')
    '$DefaultWin___WindowsEmoji' = @('WIN', 'Emoji', '#F387A1')
    '$DefaultWin___ResetVolume' = @('AUDIO', 'Mute Vol', '#E5485D')
    '$@Generic___@AdjustmentAsCommand___$DefaultWin#¤%&+?Volume' = @('AUDIO', 'Volume', '#F387A1')
    '$AgentPad___#DynamicFolder___DynamicFolder#Loupedeck.AgentPadPlugin.AgentPadWorkspaceFolder' = @('LIVE', 'AgentPad', '#F387A1')
    '$Cursor___#DynamicFolder___DynamicFolder#Loupedeck.CursorPlugin.AgentsDynamicFolder' = @('LIVE', 'Cursor Agents', '#22D3EE')
    '$Cursor___Loupedeck.CursorPlugin.NewSessionCommand' = @('NEW', 'Session', '#38BDF8')
    '$Cursor___Loupedeck.CursorPlugin.NewVoiceSessionCommand' = @('VOICE', 'Session', '#F472B6')
    '$Cursor___Loupedeck.CursorPlugin.PreviousSessionCommand' = @('PREV', 'Session', '#94A3B8')
    '$Cursor___Loupedeck.CursorPlugin.NextSessionCommand' = @('NEXT', 'Session', '#94A3B8')
    '$Cursor___Loupedeck.CursorPlugin.ModeCommand' = @('MODE', 'Agent/Ask', '#A78BFA')
    '$Cursor___Loupedeck.CursorPlugin.ModelCommand' = @('MODEL', 'Switch', '#FBBF24')
    '$Cursor___Loupedeck.CursorPlugin.AcceptAllCommand' = @('ACCEPT', 'All', '#22C55E')
    '$Cursor___Loupedeck.CursorPlugin.DenyCommand' = @('DENY', 'Reject', '#EF4444')
}

function Render-DeckPreview([string]$profileDir, [int]$pageIndex, [string]$title, [string]$outFile) {
    $json = Get-Content -Raw (Join-Path $profileDir 'ProfileInfo.json') | ConvertFrom-Json
    $page = $json.layout.layoutModes[0].workspaces[0].pressPages[$pageIndex]

    $W = 360; $H = 408
    $bmp = New-Object System.Drawing.Bitmap($W, $H, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
    $g.Clear([System.Drawing.Color]::FromArgb(255, 10, 10, 11))

    # Hardware chassis frame (retamal.xyz v3 — #111113 surface + hairline #27272B border)
    $chassis = New-RoundedRectPath 12 12 ($W - 24) ($H - 24) 22
    $chBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 17, 17, 19))
    $chPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(46, 255, 255, 255), 1.5)
    $g.FillPath($chBrush, $chassis)
    $g.DrawPath($chPen, $chassis)

    # Header bar (Signal Pink dot + Geist-style display & mono)
    $dotBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 243, 135, 161))
    $g.FillEllipse($dotBrush, 28, 30, 8, 8)
    $dotBrush.Dispose()
    $titleFont = New-Object System.Drawing.Font('Segoe UI Variable Display', 13.5, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
    $subFont = New-Object System.Drawing.Font('Cascadia Mono', 9.5, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $titleBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 247, 248, 248))
    $subBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 139, 141, 147))
    $g.DrawString($title, $titleFont, $titleBrush, 42, 25)
    $g.DrawString("RETAMAL.XYZ V3  ·  MX CREATIVE KEYPAD", $subFont, $subBrush, 28, 46)

    # 3x3 key grid
    $tileSize = 90; $gap = 14
    $startX = 31; $startY = 76
    for ($i = 0; $i -lt 9; $i++) {
        $row = [Math]::Floor($i / 3)
        $col = $i % 3
        $x = $startX + $col * ($tileSize + $gap)
        $y = $startY + $row * ($tileSize + $gap)

        # Key bezel shadow
        $bezel = New-RoundedRectPath ($x - 2) ($y - 2) ($tileSize + 4) ($tileSize + 4) 16
        $bzBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 8, 10, 14))
        $g.FillPath($bzBrush, $bezel)
        $bzBrush.Dispose(); $bezel.Dispose()

        $ctrl = $page.controls | Where-Object { $_.controlId -eq $i } | Select-Object -First 1
        $act = if ($ctrl) { [string]$ctrl.pressAction } else { '' }
        $imgPath = Join-Path $profileDir "ActionImages\$act.png"

        $clip = New-RoundedRectPath $x $y $tileSize $tileSize 14
        $state = $g.Save()
        $g.SetClip($clip)
        if ($act -and (Test-Path $imgPath)) {
            $tileImg = [System.Drawing.Image]::FromFile($imgPath)
            $g.DrawImage($tileImg, $x, $y, $tileSize, $tileSize)
            $tileImg.Dispose()
        } elseif ($NativeLabels.ContainsKey($act)) {
            $meta = $NativeLabels[$act]
            $ph = Render-PlaceholderTile $meta[0] $meta[1] $meta[2]
            $g.DrawImage($ph, $x, $y, $tileSize, $tileSize)
            $ph.Dispose()
        } elseif ($act -like '*AgentSlotCommand___*') {
            $slotNum = ($act -split '___')[-1]
            $ph = Render-PlaceholderTile "SLOT $slotNum" "Live Agent" "#38BDF8"
            $g.DrawImage($ph, $x, $y, $tileSize, $tileSize)
            $ph.Dispose()
        } else {
            $ph = Render-PlaceholderTile "KEY" "$($i + 1)" "#64748B"
            $g.DrawImage($ph, $x, $y, $tileSize, $tileSize)
            $ph.Dispose()
        }
        $g.Restore($state)
        $clip.Dispose()
    }

    $titleFont.Dispose(); $subFont.Dispose(); $titleBrush.Dispose(); $subBrush.Dispose()
    $chPen.Dispose(); $chBrush.Dispose(); $chassis.Dispose(); $g.Dispose()
    $bmp.Save($outFile, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "  preview -> $outFile"
}

$defProf = (Get-ChildItem "$StageDir\Applications\@_defaultwin\Profiles" -Directory | Select-Object -First 1).FullName
$wowProf = (Get-ChildItem "$StageDir\Applications\Wow\Profiles" -Directory | Select-Object -First 1).FullName
$curProf = (Get-ChildItem "$StageDir\Applications\Cursor\Profiles" -Directory | Select-Object -First 1).FullName
$disProf = (Get-ChildItem "$StageDir\Applications\Discord\Profiles" -Directory | Select-Object -First 1).FullName

Render-DeckPreview $defProf 0 "Page 1 — Home (Music & System)"  (Join-Path $OutDir 'general-page1.png')
Render-DeckPreview $defProf 1 "Page 2 — Daily Apps"             (Join-Path $OutDir 'apps-page2.png')
Render-DeckPreview $defProf 2 "Page 3 — AI Coding Agents"       (Join-Path $OutDir 'agents-page2.png')
Render-DeckPreview $defProf 3 "Page 4 — Gaming & Discord"       (Join-Path $OutDir 'gaming-page3.png')
Render-DeckPreview $wowProf 0 "WoW — Personaje & UI (RPG)"      (Join-Path $OutDir 'wow-character.png')
Render-DeckPreview $wowProf 1 "WoW — Raid & M+ (F14-F24)"       (Join-Path $OutDir 'wow-raid.png')
Render-DeckPreview $wowProf 2 "WoW — Suelo / World Markers"     (Join-Path $OutDir 'wow-world-markers.png')
Render-DeckPreview $wowProf 3 "WoW — Discord & Soundboard"      (Join-Path $OutDir 'wow-discord.png')
Render-DeckPreview $wowProf 4 "WoW — Tools & Web"               (Join-Path $OutDir 'wow-tools.png')
Render-DeckPreview $disProf 0 "Discord — Voz & Call"            (Join-Path $OutDir 'discord-call.png')
Render-DeckPreview $disProf 1 "Discord — Soundboard"            (Join-Path $OutDir 'discord-soundboard.png')
Render-DeckPreview $curProf 2 "Cursor — Git & PR Macros"        (Join-Path $OutDir 'cursor-git.png')
Render-DeckPreview $curProf 3 "Cursor — Live Agent Controls"    (Join-Path $OutDir 'cursor-live.png')
