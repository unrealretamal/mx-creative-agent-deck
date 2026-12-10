# Portable Generator (v4) for Logitech MX Creative Keypad (Loupedeck70) on Windows:
# - Real high-res logos everywhere (auto-fetched web logos + EXE icons + optional custom icon overrides)
# - Rich full-color WoW RPG & Raid Marker emblems (authentic Skull, Red Cross, Ready Check, Pull 10s, etc.)
# - Fixed WoW Raid slash commands (useClipboard=false + Windows hardware scan codes + chat timing)
# - Live Multi-Agent Monitoring: AgentPad Workspace (Page 2 [8]) + Page 4 Monitor Live
#   (Claude Code, Codex, OpenCode, Antigravity CLI, Cursor) + Cursor Official Plugin (Page 1 & Page 4)
param(
    [Parameter(Mandatory=$true)][string]$StageDir,
    [Parameter(Mandatory=$true)][string]$WebLogosDir,
    [string]$HomepageAssetsDir = '',
    [string]$BackupIconsDir = ''
)

$ErrorActionPreference = 'Stop'
$SEP = '#' + [char]0x00A4 + '%&+?'
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.IO.Compression.FileSystem

Add-Type -TypeDefinition @"
using System;
using System.Drawing;
using System.Runtime.InteropServices;

public static class NativeIconExtractorV3 {
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
    private static extern uint ExtractIconEx(string lpszFile, int nIconIndex, IntPtr[] phiconLarge, IntPtr[] phiconSmall, uint nIcons);

    [DllImport("user32.dll", SetLastError = true)]
    private static extern bool DestroyIcon(IntPtr hIcon);

    public static Bitmap GetExeBitmap(string exePath) {
        try {
            IntPtr[] large = new IntPtr[1];
            uint count = ExtractIconEx(exePath, 0, large, null, 1);
            if (count > 0 && large[0] != IntPtr.Zero) {
                try {
                    using (Icon ic = Icon.FromHandle(large[0])) {
                        return new Bitmap(ic.ToBitmap());
                    }
                } finally {
                    DestroyIcon(large[0]);
                }
            }
        } catch {}
        try {
            using (Icon ic = Icon.ExtractAssociatedIcon(exePath)) {
                if (ic != null) return new Bitmap(ic.ToBitmap());
            }
        } catch {}
        return null;
    }
}
"@ -ReferencedAssemblies System.Drawing

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function New-DeterministicGuid([string]$seed) {
    $md5 = [System.Security.Cryptography.MD5]::Create()
    $bytes = $md5.ComputeHash([System.Text.Encoding]::UTF8.GetBytes("diego-mx-keypad-v3::$seed"))
    $md5.Dispose()
    return ([Guid]::new($bytes)).ToString('N').ToUpperInvariant()
}

function Write-Utf8([string]$path, [string]$content) {
    $dir = Split-Path -Parent $path
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [System.IO.File]::WriteAllText($path, $content, $Utf8NoBom)
}

function Convert-Color([string]$hex, [int]$alpha = 255) {
    $hex = $hex.TrimStart('#')
    $r = [Convert]::ToInt32($hex.Substring(0,2), 16)
    $g = [Convert]::ToInt32($hex.Substring(2,2), 16)
    $b = [Convert]::ToInt32($hex.Substring(4,2), 16)
    return [System.Drawing.Color]::FromArgb($alpha, $r, $g, $b)
}

function New-RoundedRectPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function Get-IctImageBitmap([string]$ictPath) {
    if (-not (Test-Path $ictPath)) { return $null }
    try {
        $json = [System.IO.File]::ReadAllText($ictPath, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
        foreach ($item in $json.items) {
            if ($item.itemType -eq 'Image' -and $item.image) {
                $bytes = [Convert]::FromBase64String($item.image)
                $ms = New-Object System.IO.MemoryStream(,$bytes)
                $img = [System.Drawing.Image]::FromStream($ms)
                $bmp = New-Object System.Drawing.Bitmap($img)
                $img.Dispose(); $ms.Dispose()
                return $bmp
            }
        }
    } catch {}
    return $null
}

# Draws rich, full-color solid emblems (authentic WoW raid markers + vibrant dev badges)
function Draw-RichEmblem {
    param(
        [System.Drawing.Graphics]$g,
        [string]$Symbol,
        [System.Drawing.Color]$Color
    )
    $white = [System.Drawing.Color]::White
    $dark  = [System.Drawing.Color]::FromArgb(255, 16, 18, 24)
    $penW  = New-Object System.Drawing.Pen($white, 3.0)
    $penW.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $penW.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $penW.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $penC  = New-Object System.Drawing.Pen($Color, 3.0)
    $penC.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $penC.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $penC.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $penDark = New-Object System.Drawing.Pen($dark, 2.2)
    $brushC = New-Object System.Drawing.SolidBrush($Color)
    $brushW = New-Object System.Drawing.SolidBrush($white)
    $brushD = New-Object System.Drawing.SolidBrush($dark)
    $glow   = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(75, $Color.R, $Color.G, $Color.B))

    try {
        switch ($Symbol) {
            'wow_skull' {
                # Authentic WoW Raid Skull Marker: bright ivory skull, dark sockets, jaw teeth
                $ivory = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 245, 242, 232))
                $outline = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 30, 30, 36), 2.5)
                $g.FillEllipse($glow, 24, 10, 42, 42)
                $g.FillEllipse($ivory, 29, 14, 32, 26)
                $g.FillRectangle($ivory, 35, 34, 20, 12)
                $g.DrawEllipse($outline, 29, 14, 32, 26)
                $g.DrawRectangle($outline, 35, 36, 20, 10)
                # Eye sockets + nose
                $g.FillEllipse($brushD, 34, 22, 8, 8)
                $g.FillEllipse($brushD, 48, 22, 8, 8)
                $nose = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(45, 30)),(New-Object System.Drawing.PointF(42, 35)),(New-Object System.Drawing.PointF(48, 35)))
                $g.FillPolygon($brushD, $nose)
                # Teeth lines
                $g.DrawLine($penDark, 40, 39, 40, 46)
                $g.DrawLine($penDark, 45, 39, 45, 46)
                $g.DrawLine($penDark, 50, 39, 50, 46)
                $ivory.Dispose(); $outline.Dispose()
            }
            'wow_cross' {
                # Authentic WoW Raid Red Cross Marker with golden bevel
                $redBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 239, 45, 45))
                $goldPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 253, 224, 71), 2.4)
                $g.FillEllipse($glow, 22, 10, 46, 46)
                $pts = [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(33, 15)), (New-Object System.Drawing.PointF(45, 27)),
                    (New-Object System.Drawing.PointF(57, 15)), (New-Object System.Drawing.PointF(63, 21)),
                    (New-Object System.Drawing.PointF(51, 33)), (New-Object System.Drawing.PointF(63, 45)),
                    (New-Object System.Drawing.PointF(57, 51)), (New-Object System.Drawing.PointF(45, 39)),
                    (New-Object System.Drawing.PointF(33, 51)), (New-Object System.Drawing.PointF(27, 45)),
                    (New-Object System.Drawing.PointF(39, 33)), (New-Object System.Drawing.PointF(27, 21))
                )
                $g.FillPolygon($redBrush, $pts)
                $g.DrawPolygon($goldPen, $pts)
                $redBrush.Dispose(); $goldPen.Dispose()
            }
            'wow_ready' {
                # Emerald Ready Check medallion with bold white check
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.FillEllipse($brushC, 28, 16, 34, 34)
                $pts = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(36, 33)),(New-Object System.Drawing.PointF(43, 40)),(New-Object System.Drawing.PointF(54, 26)))
                $pThick = New-Object System.Drawing.Pen($white, 4.2)
                $pThick.StartCap = [System.Drawing.Drawing2D.LineCap]::Round; $pThick.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
                $g.DrawLines($pThick, $pts)
                $pThick.Dispose()
            }
            'wow_pull' {
                # Golden Pull 10s orb with bold "10"
                $g.FillEllipse($glow, 22, 10, 46, 46)
                $g.FillEllipse($brushC, 27, 15, 36, 36)
                $g.DrawEllipse($penW, 27, 15, 36, 36)
                $f = New-Object System.Drawing.Font('Segoe UI', 18, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
                $sf = New-Object System.Drawing.StringFormat; $sf.Alignment='Center'; $sf.LineAlignment='Center'
                $g.DrawString('10', $f, $brushD, (New-Object System.Drawing.RectangleF(27, 15, 36, 36)), $sf)
                $f.Dispose(); $sf.Dispose()
            }
            'wow_reload' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.FillEllipse($brushC, 28, 16, 34, 34)
                $g.DrawArc($penW, 35, 23, 20, 20, 35, 280)
                $pts = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(51, 20)),(New-Object System.Drawing.PointF(56, 26)),(New-Object System.Drawing.PointF(48, 28)))
                $g.DrawLines($penW, $pts)
            }
            'wow_map' {
                # Golden folded parchment map
                $parch = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 245, 194, 92))
                $fold  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 217, 148, 45))
                $p1 = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(27,20)),(New-Object System.Drawing.PointF(39,16)),(New-Object System.Drawing.PointF(39,45)),(New-Object System.Drawing.PointF(27,49)))
                $p2 = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(39,16)),(New-Object System.Drawing.PointF(51,21)),(New-Object System.Drawing.PointF(51,50)),(New-Object System.Drawing.PointF(39,45)))
                $p3 = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(51,21)),(New-Object System.Drawing.PointF(63,16)),(New-Object System.Drawing.PointF(63,45)),(New-Object System.Drawing.PointF(51,50)))
                $g.FillPolygon($parch, $p1); $g.FillPolygon($fold, $p2); $g.FillPolygon($parch, $p3)
                $red = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 220, 38, 38))
                $g.FillEllipse($red, 42, 28, 7, 7)
                $parch.Dispose(); $fold.Dispose(); $red.Dispose()
            }
            'wow_bag' {
                $brown = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 180, 114, 48))
                $gold  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 251, 191, 36))
                $g.FillEllipse($brown, 29, 24, 32, 25)
                $g.FillRectangle($gold, 36, 21, 18, 5)
                $top = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(35,14)),(New-Object System.Drawing.PointF(55,14)),(New-Object System.Drawing.PointF(51,22)),(New-Object System.Drawing.PointF(39,22)))
                $g.FillPolygon($brown, $top)
                $g.FillEllipse($gold, 42, 32, 6, 6)
                $brown.Dispose(); $gold.Dispose()
            }
            'wow_shield' {
                $pts = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(45,14)),(New-Object System.Drawing.PointF(61,20)),(New-Object System.Drawing.PointF(58,39)),(New-Object System.Drawing.PointF(45,50)),(New-Object System.Drawing.PointF(32,39)),(New-Object System.Drawing.PointF(29,20)))
                $g.FillPolygon($brushC, $pts)
                $goldPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 251, 191, 36), 2.8)
                $g.DrawPolygon($goldPen, $pts)
                $g.DrawLine($goldPen, 45, 17, 45, 47)
                $goldPen.Dispose()
            }
            'wow_talents' {
                $pts = New-Object System.Collections.ArrayList
                for ($i=0; $i -lt 10; $i++) {
                    $ang = (-90 + $i * 36) * [Math]::PI / 180.0
                    $rad = if ($i % 2 -eq 0) { 17.0 } else { 7.5 }
                    [void]$pts.Add((New-Object System.Drawing.PointF([float](45 + $rad * [Math]::Cos($ang)), [float](33 + $rad * [Math]::Sin($ang)))))
                }
                $arr = [System.Drawing.PointF[]]$pts.ToArray([System.Drawing.PointF])
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.FillPolygon($brushC, $arr); $g.DrawPolygon($penW, $arr)
            }
            'wow_book' {
                $p = New-RoundedRectPath 29 17 32 30 4
                $g.FillPath($brushC, $p); $g.DrawPath($penW, $p); $p.Dispose()
                $g.DrawLine($penW, 45, 17, 45, 47)
                $gold = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 251, 191, 36))
                $g.FillEllipse($gold, 34, 27, 6, 6); $g.FillEllipse($gold, 50, 27, 6, 6)
                $gold.Dispose()
            }
            'wow_eye' {
                $g.FillEllipse($glow, 22, 12, 46, 42)
                $g.FillEllipse($brushC, 26, 21, 38, 24)
                $g.DrawEllipse($penW, 26, 21, 38, 24)
                $g.FillEllipse($brushW, 38, 26, 14, 14)
                $g.FillEllipse($brushD, 42, 30, 6, 6)
            }
            'home' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $roof = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(28,32)),(New-Object System.Drawing.PointF(45,16)),(New-Object System.Drawing.PointF(62,32)))
                $g.FillPolygon($brushC, $roof)
                $g.FillRectangle($brushC, 33, 31, 24, 16)
                $g.FillRectangle($brushD, 41, 37, 8, 10)
            }
            'mic' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $p = New-RoundedRectPath 39 16 12 20 6
                $g.FillPath($brushC, $p); $p.Dispose()
                $g.DrawArc($penW, 33, 23, 24, 18, 0, 180)
                $g.DrawLine($penW, 45, 41, 45, 48)
                $g.DrawLine($penW, 38, 48, 52, 48)
            }
            'bug' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.FillEllipse($brushC, 35, 22, 20, 24)
                $g.FillEllipse($brushW, 39, 17, 12, 8)
                $g.DrawLine($penW, 35, 29, 27, 25); $g.DrawLine($penW, 35, 35, 26, 35); $g.DrawLine($penW, 35, 41, 27, 45)
                $g.DrawLine($penW, 55, 29, 63, 25); $g.DrawLine($penW, 55, 35, 64, 35); $g.DrawLine($penW, 55, 41, 63, 45)
            }
            'check' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.FillEllipse($brushC, 29, 17, 32, 32)
                $pts = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(37,33)),(New-Object System.Drawing.PointF(43,39)),(New-Object System.Drawing.PointF(54,27)))
                $g.DrawLines($penW, $pts)
            }
            'bolt' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $pts = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(49,15)),(New-Object System.Drawing.PointF(33,35)),(New-Object System.Drawing.PointF(45,35)),(New-Object System.Drawing.PointF(41,50)),(New-Object System.Drawing.PointF(57,30)),(New-Object System.Drawing.PointF(46,30)))
                $g.FillPolygon($brushC, $pts)
            }
            'camera' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $p = New-RoundedRectPath 28 22 34 24 5
                $g.FillPath($brushC, $p); $p.Dispose()
                $g.FillRectangle($brushC, 38, 17, 14, 6)
                $g.FillEllipse($brushW, 38, 27, 14, 14)
                $g.FillEllipse($brushD, 42, 31, 6, 6)
            }
            'play' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.FillEllipse($brushC, 28, 16, 34, 34)
                $tri = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(40,25)),(New-Object System.Drawing.PointF(40,41)),(New-Object System.Drawing.PointF(53,33)))
                $g.FillPolygon($brushW, $tri)
            }
            'folder' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $p = New-RoundedRectPath 27 23 36 24 4
                $g.FillPath($brushC, $p); $p.Dispose()
                $tab = New-RoundedRectPath 27 18 16 9 3
                $g.FillPath($brushC, $tab); $tab.Dispose()
            }
            'run' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $p1 = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(30,22)),(New-Object System.Drawing.PointF(44,33)),(New-Object System.Drawing.PointF(30,44)))
                $p2 = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(45,22)),(New-Object System.Drawing.PointF(59,33)),(New-Object System.Drawing.PointF(45,44)))
                $g.FillPolygon($brushC, $p1); $g.FillPolygon($brushC, $p2)
            }
            'stop' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.FillEllipse($brushC, 28, 16, 34, 34)
                $g.FillRectangle($brushW, 38, 26, 14, 14)
            }
            'plus' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.FillEllipse($brushC, 29, 17, 32, 32)
                $g.DrawLine($penW, 45, 24, 45, 42); $g.DrawLine($penW, 36, 33, 54, 33)
            }
            'minus' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.FillEllipse($brushC, 29, 17, 32, 32)
                $g.DrawLine($penW, 36, 33, 54, 33)
            }
            'prev' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $tri = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(52,19)),(New-Object System.Drawing.PointF(34,33)),(New-Object System.Drawing.PointF(52,47)))
                $g.FillPolygon($brushC, $tri)
            }
            'next' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $tri = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(38,19)),(New-Object System.Drawing.PointF(56,33)),(New-Object System.Drawing.PointF(38,47)))
                $g.FillPolygon($brushC, $tri)
            }
            'search' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.FillEllipse($brushC, 31, 18, 20, 20)
                $g.FillEllipse($brushD, 36, 23, 10, 10)
                $g.DrawLine($penC, 48, 35, 59, 46)
            }
            'chat' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $p = New-RoundedRectPath 28 18 34 24 7
                $g.FillPath($brushC, $p); $p.Dispose()
                $tail = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(34,40)),(New-Object System.Drawing.PointF(30,48)),(New-Object System.Drawing.PointF(42,42)))
                $g.FillPolygon($brushC, $tail)
                $g.DrawLine($penW, 36, 27, 54, 27); $g.DrawLine($penW, 36, 34, 48, 34)
            }
            'terminal' {
                $p = New-RoundedRectPath 28 19 34 28 6
                $g.FillPath($brushC, $p); $p.Dispose()
                $pts = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(35,27)),(New-Object System.Drawing.PointF(42,33)),(New-Object System.Drawing.PointF(35,39)))
                $g.DrawLines($penW, $pts)
                $g.DrawLine($penW, 45, 39, 54, 39)
            }
            'mail' {
                $p = New-RoundedRectPath 28 21 34 24 4
                $g.FillPath($brushC, $p); $p.Dispose()
                $pts = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(30,23)),(New-Object System.Drawing.PointF(45,35)),(New-Object System.Drawing.PointF(60,23)))
                $g.DrawLines($penW, $pts)
            }
            'copy' {
                $g.FillRectangle($brushC, 32, 24, 18, 22)
                $g.FillRectangle($brushW, 40, 18, 18, 22)
                $g.DrawRectangle($penDark, 40, 18, 18, 22)
            }
            'sidebar' {
                $p = New-RoundedRectPath 28 19 34 28 4
                $g.FillPath($brushC, $p); $p.Dispose()
                $g.FillRectangle($brushW, 41, 22, 18, 22)
            }
            'undo' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.DrawArc($penC, 36, 24, 20, 20, 270, 180)
                $g.DrawLine($penC, 34, 24, 46, 24)
                $tri = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(40,18)),(New-Object System.Drawing.PointF(31,24)),(New-Object System.Drawing.PointF(40,30)))
                $g.FillPolygon($brushC, $tri)
            }
            'redo' {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.DrawArc($penC, 34, 24, 20, 20, 90, 180)
                $g.DrawLine($penC, 44, 24, 56, 24)
                $tri = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(50,18)),(New-Object System.Drawing.PointF(59,24)),(New-Object System.Drawing.PointF(50,30)))
                $g.FillPolygon($brushC, $tri)
            }
            'rect' { $g.FillRectangle($brushC, 31, 20, 28, 26); $g.DrawRectangle($penW, 31, 20, 28, 26) }
            'ellipse' { $g.FillEllipse($brushC, 30, 19, 30, 28); $g.DrawEllipse($penW, 30, 19, 30, 28) }
            'line' { $g.DrawLine($penC, 31, 45, 59, 19); $g.FillEllipse($brushW, 28, 42, 7, 7); $g.FillEllipse($brushW, 55, 16, 7, 7) }
            'frame' {
                $g.DrawLine($penC, 36, 17, 36, 48); $g.DrawLine($penC, 54, 17, 54, 48)
                $g.DrawLine($penC, 29, 24, 61, 24); $g.DrawLine($penC, 29, 41, 61, 41)
            }
            'cursor_ptr' {
                $pts = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(36,18)),(New-Object System.Drawing.PointF(36,46)),(New-Object System.Drawing.PointF(43,39)),(New-Object System.Drawing.PointF(50,47)),(New-Object System.Drawing.PointF(54,43)),(New-Object System.Drawing.PointF(47,36)),(New-Object System.Drawing.PointF(56,36)))
                $g.FillPolygon($brushC, $pts); $g.DrawPolygon($penW, $pts)
            }
            'deafen' {
                $g.FillEllipse($glow, 22, 10, 46, 46)
                $g.DrawArc($penW, 30, 18, 30, 28, 180, 180)
                $g.FillRectangle($brushC, 27, 30, 8, 15)
                $g.FillRectangle($brushC, 55, 30, 8, 15)
                $slashPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 239, 68, 68), 3.8)
                $slashPen.StartCap = 'Round'; $slashPen.EndCap = 'Round'
                $g.DrawLine($slashPen, 26, 46, 64, 18)
                $slashPen.Dispose()
            }
            'hangup' {
                $g.FillEllipse($glow, 22, 10, 46, 46)
                $redB = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 239, 68, 68))
                $g.FillEllipse($redB, 25, 13, 40, 40)
                $phonePen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 4.5)
                $phonePen.StartCap = 'Round'; $phonePen.EndCap = 'Round'
                $g.DrawArc($phonePen, 31, 28, 28, 16, 200, 140)
                $g.FillRectangle($brushW, 30, 34, 7, 6)
                $g.FillRectangle($brushW, 53, 34, 7, 6)
                $redB.Dispose(); $phonePen.Dispose()
            }
            'soundboard' {
                $g.FillEllipse($glow, 22, 10, 46, 46)
                $b1 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 88, 101, 242))
                $b2 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 56, 189, 248))
                $b3 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 244, 114, 182))
                $g.FillRectangle($b1, 28, 30, 7, 17)
                $g.FillRectangle($b2, 38, 18, 7, 29)
                $g.FillRectangle($b3, 48, 24, 7, 23)
                $g.FillRectangle($brushW, 58, 33, 6, 14)
                $b1.Dispose(); $b2.Dispose(); $b3.Dispose()
            }
            'maricarmen' {
                $g.FillEllipse($glow, 20, 9, 50, 50)
                # Megaphone body
                $cone = [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(26, 32)),
                    (New-Object System.Drawing.PointF(48, 19)),
                    (New-Object System.Drawing.PointF(48, 45)),
                    (New-Object System.Drawing.PointF(26, 38))
                )
                $g.FillPolygon($brushC, $cone)
                $g.DrawPolygon($penW, $cone)
                $g.FillRectangle($brushW, 29, 38, 6, 10)
                # Vibrant sound waves
                $wavePen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 251, 191, 36), 3.0)
                $wavePen.StartCap = 'Round'; $wavePen.EndCap = 'Round'
                $g.DrawArc($wavePen, 47, 23, 12, 18, -55, 110)
                $wavePen.Dispose()
            }
            'wow_mount' {
                $g.FillEllipse($glow, 20, 9, 50, 50)
                # Golden winged mount emblem (horseshoe + wings)
                $goldPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 251, 191, 36), 4.5)
                $goldPen.StartCap = 'Round'; $goldPen.EndCap = 'Round'
                $g.DrawArc($goldPen, 31, 17, 28, 30, 150, 240)
                $w1 = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(29,28)),(New-Object System.Drawing.PointF(17,20)),(New-Object System.Drawing.PointF(20,30)),(New-Object System.Drawing.PointF(28,34)))
                $w2 = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(61,28)),(New-Object System.Drawing.PointF(73,20)),(New-Object System.Drawing.PointF(70,30)),(New-Object System.Drawing.PointF(62,34)))
                $g.FillPolygon($brushW, $w1); $g.FillPolygon($brushW, $w2)
                $g.FillEllipse($brushW, 41, 28, 8, 8)
                $goldPen.Dispose()
            }
            'wm_square' {
                $g.FillEllipse($glow, 21, 10, 48, 48)
                $sqB = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 56, 189, 248))
                $sqP = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 224, 242, 254), 3.0)
                $g.FillRectangle($sqB, 30, 18, 30, 30)
                $g.DrawRectangle($sqP, 30, 18, 30, 30)
                $sqB.Dispose(); $sqP.Dispose()
            }
            'wm_triangle' {
                $g.FillEllipse($glow, 21, 10, 48, 48)
                $tri = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(45,15)),(New-Object System.Drawing.PointF(63,47)),(New-Object System.Drawing.PointF(27,47)))
                $trB = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 34, 197, 94))
                $trP = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 220, 252, 231), 3.0)
                $g.FillPolygon($trB, $tri); $g.DrawPolygon($trP, $tri)
                $trB.Dispose(); $trP.Dispose()
            }
            'wm_diamond' {
                $g.FillEllipse($glow, 21, 10, 48, 48)
                $dia = [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(45,14)),(New-Object System.Drawing.PointF(63,33)),(New-Object System.Drawing.PointF(45,51)),(New-Object System.Drawing.PointF(27,33)))
                $diB = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 192, 132, 252))
                $diP = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 243, 232, 255), 3.0)
                $g.FillPolygon($diB, $dia); $g.DrawPolygon($diP, $dia)
                $diB.Dispose(); $diP.Dispose()
            }
            'wm_star' {
                $g.FillEllipse($glow, 20, 9, 50, 50)
                $pts = New-Object System.Collections.ArrayList
                for ($i = 0; $i -lt 10; $i++) {
                    $ang = (-90 + $i * 36) * [Math]::PI / 180.0
                    $rad = if ($i % 2 -eq 0) { 19.0 } else { 8.5 }
                    [void]$pts.Add((New-Object System.Drawing.PointF((45 + [Math]::Cos($ang) * $rad), (33 + [Math]::Sin($ang) * $rad))))
                }
                $stB = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 250, 204, 21))
                $stP = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 254, 249, 195), 2.2)
                $arr = [System.Drawing.PointF[]]$pts.ToArray([System.Drawing.PointF])
                $g.FillPolygon($stB, $arr); $g.DrawPolygon($stP, $arr)
                $stB.Dispose(); $stP.Dispose()
            }
            'wm_circle' {
                $g.FillEllipse($glow, 21, 10, 48, 48)
                $ciB = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 251, 146, 60))
                $ciP = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 255, 237, 213), 3.2)
                $g.FillEllipse($ciB, 28, 16, 34, 34)
                $g.DrawEllipse($ciP, 28, 16, 34, 34)
                $g.FillEllipse($brushD, 39, 27, 12, 12)
                $ciB.Dispose(); $ciP.Dispose()
            }
            'wm_moon' {
                $g.FillEllipse($glow, 21, 10, 48, 48)
                $mB = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 191, 219, 254))
                $g.FillEllipse($mB, 28, 16, 32, 32)
                $cutB = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 18, 24, 38))
                $g.FillEllipse($cutB, 38, 14, 26, 26)
                $mB.Dispose(); $cutB.Dispose()
            }
            'wm_clear' {
                $g.FillEllipse($glow, 21, 10, 48, 48)
                $clP = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 229, 72, 93), 4.0)
                $clP.StartCap = 'Round'; $clP.EndCap = 'Round'
                $g.DrawEllipse($clP, 28, 16, 34, 34)
                $g.DrawLine($clP, 33, 45, 57, 21)
                $clP.Dispose()
            }
            'wow_hearth' {
                $g.FillEllipse($glow, 20, 9, 50, 50)
                # Carved hearthstone slab + glowing azure swirl
                $stone = [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(45, 14)),
                    (New-Object System.Drawing.PointF(60, 23)),
                    (New-Object System.Drawing.PointF(58, 45)),
                    (New-Object System.Drawing.PointF(45, 51)),
                    (New-Object System.Drawing.PointF(32, 45)),
                    (New-Object System.Drawing.PointF(30, 23))
                )
                $stB = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 226, 232, 240))
                $stP = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 148, 163, 184), 2.2)
                $swP = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 56, 189, 248), 3.4)
                $swP.StartCap = 'Round'; $swP.EndCap = 'Round'
                $g.FillPolygon($stB, $stone); $g.DrawPolygon($stP, $stone)
                $g.DrawArc($swP, 35, 23, 20, 20, 20, 290)
                $g.FillEllipse($brushC, 42, 30, 6, 6)
                $stB.Dispose(); $stP.Dispose(); $swP.Dispose()
            }
            'wow_lust' {
                $g.FillEllipse($glow, 20, 9, 50, 50)
                # Heroism / Bloodlust lightning roar emblem
                $bolt = [System.Drawing.PointF[]]@(
                    (New-Object System.Drawing.PointF(49, 13)),
                    (New-Object System.Drawing.PointF(31, 34)),
                    (New-Object System.Drawing.PointF(44, 34)),
                    (New-Object System.Drawing.PointF(39, 51)),
                    (New-Object System.Drawing.PointF(60, 29)),
                    (New-Object System.Drawing.PointF(47, 29))
                )
                $g.FillPolygon($brushC, $bolt)
                $g.DrawPolygon($penW, $bolt)
            }
            'wow_potion' {
                $g.FillEllipse($glow, 20, 9, 50, 50)
                # RPG health/combat potion flask
                $g.FillRectangle($brushW, 40, 15, 10, 6)
                $g.FillEllipse($brushC, 30, 25, 30, 26)
                $g.DrawEllipse($penW, 30, 25, 30, 26)
                $g.FillEllipse($brushW, 36, 30, 6, 6)
            }
            'wow_group' {
                $g.FillEllipse($glow, 20, 9, 50, 50)
                # WoW Dungeon / M+ Group Finder green eye emblem
                $g.FillEllipse($brushC, 25, 22, 40, 22)
                $g.DrawEllipse($penW, 25, 22, 40, 22)
                $g.FillEllipse($brushW, 37, 25, 16, 16)
                $g.FillEllipse($brushD, 41, 29, 8, 8)
                $g.FillEllipse($brushW, 40, 28, 3, 3)
            }
            default {
                $g.FillEllipse($glow, 23, 11, 44, 44)
                $g.FillEllipse($brushC, 29, 17, 32, 32)
                $f = New-Object System.Drawing.Font('Segoe UI', $(if ($Symbol.Length -le 2) { 17 } else { 12 }), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
                $sf = New-Object System.Drawing.StringFormat; $sf.Alignment='Center'; $sf.LineAlignment='Center'
                $g.DrawString($Symbol, $f, $brushD, (New-Object System.Drawing.RectangleF(29, 17, 32, 32)), $sf)
                $f.Dispose(); $sf.Dispose()
            }
        }
    } finally {
        $penW.Dispose(); $penC.Dispose(); $penDark.Dispose(); $brushC.Dispose(); $brushW.Dispose(); $brushD.Dispose(); $glow.Dispose()
    }
}

# Renders 90x90 PNG key icon in retamal.xyz v3 dark theme (#0A0A0B / #111113 / #27272B hairline + Signal Pink #F387A1)
# or Respawn-style ornate RPG gold-bevel frame for World of Warcraft keys (-RpgFrame).
function New-KeyIconPng {
    param(
        [string]$Label = '',
        [string]$Symbol = '',
        [string]$AccentHex = '#F387A1',
        [string]$BgHex = '#111113',
        [string]$FullBleedLogo = '',
        [string]$LogoPng = '',
        [string]$ExeIcon = '',
        [string]$IctIcon = '',
        [string]$Badge = '',
        [bool]$RpgFrame = $false
    )
    $size = 90
    $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    # retamal.xyz v3 design tokens
    $v3Bg      = Convert-Color '#0A0A0B'
    $v3Surface = Convert-Color '#111113'
    $v3Line    = [System.Drawing.Color]::FromArgb(46, 255, 255, 255)
    $v3Text    = Convert-Color '#F7F8F8'
    $v3Ink     = Convert-Color '#0A0A0B'

    $logoBmp = $null
    $isFull = $false

    if ($FullBleedLogo -and (Test-Path $FullBleedLogo)) {
        $tmp = [System.Drawing.Image]::FromFile($FullBleedLogo)
        $logoBmp = New-Object System.Drawing.Bitmap($tmp)
        $tmp.Dispose()
        $isFull = $true
    } elseif ($LogoPng -and (Test-Path $LogoPng)) {
        $tmp = [System.Drawing.Image]::FromFile($LogoPng)
        $logoBmp = New-Object System.Drawing.Bitmap($tmp)
        $tmp.Dispose()
    } elseif ($IctIcon -and (Test-Path $IctIcon)) {
        $logoBmp = Get-IctImageBitmap $IctIcon
    } elseif ($ExeIcon -and (Test-Path $ExeIcon)) {
        $logoBmp = [NativeIconExtractorV3]::GetExeBitmap($ExeIcon)
    }

    if ($logoBmp -ne $null) {
        try {
            if ($isFull) {
                $g.Clear([System.Drawing.Color]::Black)
                $g.DrawImage($logoBmp, 0, 0, $size, $size)
            } else {
                $g.Clear($v3Bg)
                $tilePath = New-RoundedRectPath 3 3 84 84 16
                $bgBrush = New-Object System.Drawing.SolidBrush((Convert-Color $BgHex))
                $g.FillPath($bgBrush, $tilePath)
                $borderPen = New-Object System.Drawing.Pen((Convert-Color $AccentHex 145), 2.0)
                $g.DrawPath($borderPen, $tilePath)
                $tilePath.Dispose(); $bgBrush.Dispose(); $borderPen.Dispose()

                if ($Label) {
                    $g.DrawImage($logoBmp, 20, 9, 50, 50)
                    $sf = New-Object System.Drawing.StringFormat; $sf.Alignment='Center'; $sf.LineAlignment='Center'
                    $f = New-Object System.Drawing.Font('Segoe UI Semibold', 11.5, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
                    $lb = New-Object System.Drawing.SolidBrush($v3Text)
                    $g.DrawString($Label, $f, $lb, (New-Object System.Drawing.RectangleF(4, 61, 82, 24)), $sf)
                    $f.Dispose(); $lb.Dispose(); $sf.Dispose()
                } else {
                    # Big prominent logo (exact previous iteration sizing)
                    $g.DrawImage($logoBmp, 11, 11, 68, 68)
                }
            }

            if ($Badge) {
                $bw = [Math]::Max(28, ($Badge.Length * 7.2) + 10)
                $bx = 84 - $bw
                $bp = New-RoundedRectPath $bx 5 $bw 18 6
                $bb = New-Object System.Drawing.SolidBrush((Convert-Color $AccentHex 245))
                $g.FillPath($bb, $bp)
                $bf = New-Object System.Drawing.Font('Cascadia Mono SemiBold', 9.2, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
                $bt = New-Object System.Drawing.SolidBrush($v3Ink)
                $sf = New-Object System.Drawing.StringFormat; $sf.Alignment='Center'; $sf.LineAlignment='Center'
                $g.DrawString($Badge, $bf, $bt, (New-Object System.Drawing.RectangleF($bx, 5, $bw, 18)), $sf)
                $bp.Dispose(); $bb.Dispose(); $bf.Dispose(); $bt.Dispose(); $sf.Dispose()
            }
        } finally {
            $logoBmp.Dispose()
        }
    } else {
        $accentColor = Convert-Color $AccentHex
        $g.Clear($v3Bg)

        $tilePath = New-RoundedRectPath 3 3 84 84 14
        if ($RpgFrame) {
            # Respawn-Icons inspired WoW RPG gold-bevel & obsidian frame
            $bgBrush = New-Object System.Drawing.SolidBrush((Convert-Color $BgHex))
            $g.FillPath($bgBrush, $tilePath)
            $outerGold = New-Object System.Drawing.Pen((Convert-Color '#C89B3C' 220), 2.4)
            $g.DrawPath($outerGold, $tilePath)
            $innerPath = New-RoundedRectPath 6.5 6.5 77 77 11
            $innerPen = New-Object System.Drawing.Pen((Convert-Color $AccentHex 165), 1.3)
            $g.DrawPath($innerPen, $innerPath)
            # Corner rivets (gold RPG framing)
            $rivetB = New-Object System.Drawing.SolidBrush((Convert-Color '#F3D58D' 230))
            foreach ($pt in @(@(8,8), @(79,8), @(8,79), @(79,79))) { $g.FillEllipse($rivetB, $pt[0], $pt[1], 3, 3) }
            $outerGold.Dispose(); $innerPen.Dispose(); $innerPath.Dispose(); $rivetB.Dispose(); $bgBrush.Dispose()
        } else {
            # retamal.xyz v3 crisp dark surface + hairline border + subtle accent rail
            $bgBrush = New-Object System.Drawing.SolidBrush($v3Surface)
            $g.FillPath($bgBrush, $tilePath)
            $borderPen = New-Object System.Drawing.Pen($v3Line, 1.4)
            $g.DrawPath($borderPen, $tilePath)
            $railBrush = New-Object System.Drawing.SolidBrush((Convert-Color $AccentHex 235))
            $railPath = New-RoundedRectPath 33 82 24 2.6 1.3
            $g.FillPath($railBrush, $railPath)
            $railPath.Dispose(); $railBrush.Dispose(); $bgBrush.Dispose(); $borderPen.Dispose()
        }

        Draw-RichEmblem -g $g -Symbol $Symbol -Color $accentColor

        if ($Badge) {
            $bw = [Math]::Max(26, ($Badge.Length * 6.8) + 10)
            $bx = 83 - $bw
            $bp = New-RoundedRectPath $bx 6 $bw 16 5
            $bb = New-Object System.Drawing.SolidBrush((Convert-Color $AccentHex 245))
            $g.FillPath($bb, $bp)
            $bf = New-Object System.Drawing.Font('Cascadia Mono SemiBold', 8.8, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
            $bt = New-Object System.Drawing.SolidBrush($v3Ink)
            $bsf = New-Object System.Drawing.StringFormat; $bsf.Alignment='Center'; $bsf.LineAlignment='Center'
            $g.DrawString($Badge, $bf, $bt, (New-Object System.Drawing.RectangleF($bx, 6, $bw, 16)), $bsf)
            $bp.Dispose(); $bb.Dispose(); $bf.Dispose(); $bt.Dispose(); $bsf.Dispose()
        }

        if ($Label) {
            $sf = New-Object System.Drawing.StringFormat; $sf.Alignment='Center'; $sf.LineAlignment='Center'
            $labelFontSize = if ($Label.Length -gt 11 -and -not $Label.Contains("`n")) { 10.2 } else { 11.2 }
            $labelFont = New-Object System.Drawing.Font('Segoe UI Variable Display', $labelFontSize, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
            $labelBrush = New-Object System.Drawing.SolidBrush($v3Text)
            $g.DrawString($Label, $labelFont, $labelBrush, (New-Object System.Drawing.RectangleF(5, 53, 80, 27)), $sf)
            $labelFont.Dispose(); $labelBrush.Dispose(); $sf.Dispose()
        }

        $tilePath.Dispose()
    }

    $g.Dispose()
    $ms = New-Object System.IO.MemoryStream
    $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    $bytes = $ms.ToArray()
    $ms.Dispose()
    return $bytes
}

function Write-ActionIconFiles([string]$profileDir, [string]$macroName, [byte[]]$pngBytes) {
    $iconsDir = Join-Path $profileDir 'ActionIcons'
    $imagesDir = Join-Path $profileDir 'ActionImages'
    New-Item -ItemType Directory -Force -Path $iconsDir, $imagesDir | Out-Null

    $actionKey = "`$@Generic___@Macro___$macroName"
    [System.IO.File]::WriteAllBytes((Join-Path $imagesDir "$actionKey.png"), $pngBytes)

    $b64 = [Convert]::ToBase64String($pngBytes)
    $ict = [ordered]@{
        backgroundColor = 4278190080
        items = @(
            [ordered]@{
                image = $b64
                imageFileName = ''
                imageColor = 4294967295
                imageRotation = 'None'
                isVisible = $true
                itemType = 'Image'
                area = [ordered]@{ x = 0; y = 0; width = 100; height = 100 }
            },
            [ordered]@{
                text = ''
                originalText = $null
                textColor = 4294967295
                fontSize = 5
                fontName = 'Brown Logitech Pan Light'
                isVisible = $true
                itemType = 'Text'
                area = [ordered]@{ x = 0; y = 65; width = 100; height = 30 }
            }
        )
    }
    Write-Utf8 (Join-Path $iconsDir "$actionKey.ict") ($ict | ConvertTo-Json -Depth 10)
}

function New-KeyAction([string]$id, [string]$keySpec) {
    return [ordered]@{
        '$type' = 'Loupedeck.Service.MacroActionEditorCommand, LoupedeckService'
        name = $id
        templateName = '$@Generic___@KeyboardKey'
        actionParameters = [ordered]@{
            '$type' = 'System.Collections.Generic.Dictionary`2[[System.String, System.Private.CoreLib],[System.String, System.Private.CoreLib]], System.Private.CoreLib'
            keyboardKey = $keySpec
        }
    }
}

function New-SendTextAction([string]$id, [string]$text, [bool]$useClipboard = $true) {
    return [ordered]@{
        '$type' = 'Loupedeck.Service.MacroActionEditorCommand, LoupedeckService'
        name = $id
        templateName = '$@Generic___@SendText'
        actionParameters = [ordered]@{
            '$type' = 'System.Collections.Generic.Dictionary`2[[System.String, System.Private.CoreLib],[System.String, System.Private.CoreLib]], System.Private.CoreLib'
            text = $text
            useClipboard = $(if ($useClipboard) { 'true' } else { 'false' })
        }
    }
}

# Hardware-scancode Return key (exact string from Diego's Windows Logi Options+)
$ReturnHw = "Return___403249161___Return___win-13${SEP}0${SEP}403249161${SEP}28"

function New-MacroSpec([string]$seedKey, [hashtable]$def) {
    $macroId = New-DeterministicGuid $seedKey
    $editorCmds = New-Object System.Collections.ArrayList
    $steps = New-Object System.Collections.ArrayList
    $showSingle = $false

    switch ($def.type) {
        'app' {
            $showSingle = $true
            $argsPart = if ($def.args) { $def.args } else { '' }
            $workPart = if ($def.workDir) { $def.workDir } else { '' }
            if ($argsPart -or $workPart) {
                [void]$steps.Add("`$@Generic___@ExecuteApplication___$($def.exe)||$argsPart||$workPart")
            } else {
                [void]$steps.Add("`$@Generic___@ExecuteApplication___$($def.exe)")
            }
        }
        'url' {
            $showSingle = $true
            [void]$steps.Add("`$@Generic___@OpenUrl___$($def.url)")
        }
        'key' {
            $kid = New-DeterministicGuid "$seedKey-k0"
            [void]$editorCmds.Add((New-KeyAction $kid $def.key))
            [void]$steps.Add($kid)
        }
        'prompt' {
            $tid = New-DeterministicGuid "$seedKey-txt"
            [void]$editorCmds.Add((New-SendTextAction $tid $def.text $true))
            [void]$steps.Add($tid)
            if ($def.sendEnter -ne $false) {
                $eid = New-DeterministicGuid "$seedKey-ret"
                [void]$editorCmds.Add((New-KeyAction $eid $ReturnHw))
                [void]$steps.Add('$@Generic___@Sleep___120')
                [void]$steps.Add($eid)
            }
        }
        'wow_slash' {
            # FIXED FOR WOW:
            # 1) Hardware scan-code Return opens chat reliably in DirectX/RawInput
            # 2) 200ms sleep ensures WoW chat box captures input
            # 3) useClipboard=$false types directly WITHOUT sending Ctrl+V (which toggles WoW Nameplates!)
            # 4) 150ms sleep + Hardware scan-code Return submits the command
            $e1 = New-DeterministicGuid "$seedKey-e1"
            $t1 = New-DeterministicGuid "$seedKey-t1"
            $e2 = New-DeterministicGuid "$seedKey-e2"
            [void]$editorCmds.Add((New-KeyAction $e1 $ReturnHw))
            [void]$editorCmds.Add((New-SendTextAction $t1 $def.text $false))
            [void]$editorCmds.Add((New-KeyAction $e2 $ReturnHw))
            [void]$steps.Add($e1)
            [void]$steps.Add('$@Generic___@Sleep___200')
            [void]$steps.Add($t1)
            [void]$steps.Add('$@Generic___@Sleep___150')
            [void]$steps.Add($e2)
        }
        'home' {
            $showSingle = $true
            [void]$steps.Add('$@Generic___@ExecuteApplication___C:\Windows\explorer.exe||||C:\Windows')
        }
        'paste_enter' {
            $v = New-DeterministicGuid "$seedKey-v"
            $r = New-DeterministicGuid "$seedKey-r"
            [void]$editorCmds.Add((New-KeyAction $v "ControlOrCommand+KeyV___403249161___Ctrl+V___win-86${SEP}128${SEP}403249161${SEP}47"))
            [void]$editorCmds.Add((New-KeyAction $r $ReturnHw))
            [void]$steps.Add($v)
            [void]$steps.Add('$@Generic___@Sleep___120')
            [void]$steps.Add($r)
        }
    }

    $macro = [ordered]@{
        '$type' = 'Loupedeck.Service.ApplicationProfileMacroCommand, LoupedeckService'
        isCommand = $true
        name = $macroId
        displayName = $def.name
        description = $(if ($def.desc) { $def.desc } else { '' })
        groupName = ''
        superGroupName = '@macro'
        supportedOs = 'All'
        supportedModes = @('main', 'system')
        showAsSingleAction = $showSingle
        actionEditorCommands = @($editorCmds)
        isMultiState = $false
        actions = @($steps)
    }

    $png = New-KeyIconPng `
        -Label $(if ($def.ContainsKey('label')) { $def.label } else { $def.name }) `
        -Symbol $(if ($def.symbol) { $def.symbol } else { $def.name.Substring(0, [Math]::Min(2, $def.name.Length)) }) `
        -AccentHex $(if ($def.accent) { $def.accent } else { '#F387A1' }) `
        -BgHex $(if ($def.bg) { $def.bg } else { '#111113' }) `
        -FullBleedLogo $(if ($def.fullLogo) { $def.fullLogo } else { '' }) `
        -LogoPng $(if ($def.logoPng) { $def.logoPng } else { '' }) `
        -ExeIcon $(if ($def.exeIcon) { $def.exeIcon } else { '' }) `
        -IctIcon $(if ($def.ictIcon) { $def.ictIcon } else { '' }) `
        -Badge $(if ($def.badge) { $def.badge } else { '' }) `
        -RpgFrame $(if ($def.rpgFrame) { [bool]$def.rpgFrame } else { $false })

    return @{
        MacroId = $macroId
        ActionRef = "`$@Generic___@Macro___$macroId"
        Macro = $macro
        PngBytes = $png
    }
}

function Resolve-LogoPath([string]$primaryDir, [string]$primaryFile, [string]$fallbackPath = '') {
    if ($primaryDir) {
        $p = Join-Path $primaryDir $primaryFile
        if (Test-Path $p) { return $p }
    }
    return $fallbackPath
}

$HomeDir = $env:USERPROFILE
$LocalApp = $env:LOCALAPPDATA
$PF = $env:ProgramFiles
$PF86 = ${env:ProgramFiles(x86)}

# Downloaded official high-res web/brand logos
$WL = @{
    Claude       = (Join-Path $WebLogosDir 'claude.png')
    Codex        = (Join-Path $WebLogosDir 'codex.png')
    Cursor       = (Join-Path $WebLogosDir 'cursor.png')
    OpenCode     = (Join-Path $WebLogosDir 'opencode.png')
    Grok         = (Join-Path $WebLogosDir 'grok.png')
    GitHub       = (Join-Path $WebLogosDir 'github.png')
    BattleNet    = (Join-Path $WebLogosDir 'battlenet.png')
    Discord      = (Join-Path $WebLogosDir 'discord.png')
    CurseForge   = (Join-Path $WebLogosDir 'curseforge.png')
    Wowhead      = (Join-Path $WebLogosDir 'wowhead.png')
    RaiderIO     = (Join-Path $WebLogosDir 'raiderio.png')
    WarcraftLogs = (Join-Path $WebLogosDir 'warcraftlogs.png')
    Murlok       = (Join-Path $WebLogosDir 'murlok.png')
    Raidbots     = (Join-Path $WebLogosDir 'raidbots.png')
    YouTube      = (Join-Path $WebLogosDir 'youtube.png')
    Git          = (Join-Path $WebLogosDir 'git.png')
    Gmail        = (Join-Path $WebLogosDir 'gmail.png')
    Firefox      = (Join-Path $WebLogosDir 'firefox.png')
    Spotify      = (Join-Path $WebLogosDir 'spotify.png')
    Notion       = (Join-Path $WebLogosDir 'notion.png')
    Obsidian     = (Join-Path $WebLogosDir 'obsidian.png')
    Granola      = (Join-Path $WebLogosDir 'granola.png')
    Razer        = (Join-Path $WebLogosDir 'razer.png')
    Nvidia       = (Join-Path $WebLogosDir 'nvidia.png')
}

# Optional Logi cached .ict overrides (falls back cleanly to web/EXE icons on fresh machines)
$ICT = @{
    Antigravity = (Resolve-LogoPath $BackupIconsDir '$@Generic___@Macro___692E5035BCE54FCCBF0A56F69B9F00CD.ict')
    PowerShell  = (Resolve-LogoPath $BackupIconsDir '$@Generic___@Macro___E6B5AD64D2FA4545B74F6D5640C617F1.ict')
    BattleNet   = (Resolve-LogoPath $BackupIconsDir '$@Generic___@Macro___AD59C8297BC743F6BA1BBA4B09829236.ict')
    LogiPlus    = (Resolve-LogoPath $BackupIconsDir '$@Generic___@Macro___6973C7EB2C71468ABC82C88F49882625.ict')
}

# Optional homepage PNG overrides (falls back automatically to downloaded high-res web logos)
$HP = @{
    Claude  = (Resolve-LogoPath $HomepageAssetsDir 'claude.png'   $WL.Claude)
    Codex   = (Resolve-LogoPath $HomepageAssetsDir 'codex.png'    $WL.Codex)
    Cursor  = (Resolve-LogoPath $HomepageAssetsDir 'cursor.png'   $WL.Cursor)
    GrokBot = (Resolve-LogoPath $HomepageAssetsDir 'grok-bot.png' $WL.Grok)
    GitHub  = (Resolve-LogoPath $HomepageAssetsDir 'github.png'   $WL.GitHub)
}

$EXE = @{
    Antigravity = (Join-Path $LocalApp 'Programs\antigravity\Antigravity.exe')
    Cursor      = (Join-Path $LocalApp 'Programs\cursor\Cursor.exe')
    GrokBot     = (Join-Path $LocalApp 'Programs\Grok Bot\Grok Bot.exe')
    Granola     = (Join-Path $LocalApp 'Programs\@granoladesktop\Granola.exe')
    Pencil      = (Join-Path $LocalApp 'Programs\Pen\Pen.exe')
    Notion      = (Join-Path $LocalApp 'Programs\Notion\Notion.exe')
    Obsidian    = (Join-Path $LocalApp 'Programs\Obsidian\Obsidian.exe')
    CurseForge  = (Join-Path $LocalApp 'Programs\CurseForge Windows\CurseForge.exe')
    WT          = (Join-Path $LocalApp 'Microsoft\WindowsApps\wt.exe')
    Discord     = (Join-Path $LocalApp 'Discord\Update.exe')
    BattleNet   = (Join-Path $PF86 'Battle.net\Battle.net Launcher.exe')
    WoW         = (Join-Path $PF86 'World of Warcraft\World of Warcraft Launcher.exe')
    Overwatch   = (Join-Path $PF86 'Overwatch\Overwatch Launcher.exe')
    Hearthstone = (Join-Path $PF86 'Hearthstone\Hearthstone Beta Launcher.exe')
    Razer       = (Join-Path $PF 'Razer\RazerAppEngine\RazerAppEngine.exe')
    Nvidia      = (Join-Path $PF 'NVIDIA Corporation\NVIDIA App\CEF\NVIDIA App.exe')
}

# Verified Live Plugin Action IDs
$AGENTPAD_WORKSPACE = '$AgentPad___#DynamicFolder___DynamicFolder#Loupedeck.AgentPadPlugin.AgentPadWorkspaceFolder'
$CURSOR_AGENTS      = '$Cursor___#DynamicFolder___DynamicFolder#Loupedeck.CursorPlugin.AgentsDynamicFolder'

# Keyboard shortcuts (including Windows hardware scan codes for WoW DirectX/RawInput!)
$K = @{
    WinH        = "Windows+KeyH___67699721___Win+H___win-72${SEP}8${SEP}67699721${SEP}35"
    CtrlL       = 'ControlOrCommand+KeyL___67699721___Ctrl+L___'
    CtrlI       = 'ControlOrCommand+KeyI___67699721___Ctrl+I___'
    CtrlP       = 'ControlOrCommand+KeyP___67699721___Ctrl+P___'
    CtrlShiftP  = 'ControlOrCommand+Shift+KeyP___67699721___Ctrl+Shift+P___'
    CtrlShiftF  = 'ControlOrCommand+Shift+KeyF___67699721___Ctrl+Shift+F___'
    CtrlShiftG  = 'ControlOrCommand+Shift+KeyG___67699721___Ctrl+Shift+G___'
    CtrlPgUp    = 'ControlOrCommand+PageUp___67699721___Ctrl+PageUp___'
    CtrlPgDn    = 'ControlOrCommand+PageDown___67699721___Ctrl+PageDown___'
    CtrlTab     = 'ControlOrCommand+Tab___67699721___Ctrl+Tab___'
    CtrlShiftTab= 'ControlOrCommand+Shift+Tab___67699721___Ctrl+Shift+Tab___'
    CtrlShiftT  = 'ControlOrCommand+Shift+KeyT___67699721___Ctrl+Shift+T___'
    AltShiftD   = 'AltOrOption+Shift+KeyD___67699721___Alt+Shift+D___'
    CtrlC       = "ControlOrCommand+KeyC___403249161___Ctrl+C___win-67${SEP}128${SEP}403249161${SEP}46"
    CtrlV       = "ControlOrCommand+KeyV___403249161___Ctrl+V___win-86${SEP}128${SEP}403249161${SEP}47"
    CtrlA       = 'ControlOrCommand+KeyA___67699721___Ctrl+A___'
    CtrlB       = 'ControlOrCommand+KeyB___67699721___Ctrl+B___'
    CtrlK       = 'ControlOrCommand+KeyK___67699721___Ctrl+K___'
    CtrlN       = 'ControlOrCommand+KeyN___67699721___Ctrl+N___'
    CtrlR       = 'ControlOrCommand+KeyR___67699721___Ctrl+R___'
    CtrlZ       = 'ControlOrCommand+KeyZ___67699721___Ctrl+Z___'
    CtrlShiftZ  = 'ControlOrCommand+Shift+KeyZ___67699721___Ctrl+Shift+Z___'
    CtrlD       = 'ControlOrCommand+KeyD___67699721___Ctrl+D___'
    CtrlG       = 'ControlOrCommand+KeyG___67699721___Ctrl+G___'
    Ctrl0       = 'ControlOrCommand+Digit0___67699721___Ctrl+0___'
    CtrlEqual   = 'ControlOrCommand+Equal___67699721___Ctrl+=___'
    CtrlMinus   = 'ControlOrCommand+Minus___67699721___Ctrl+-___'
    KeyV        = "KeyV___403249161___V___win-86${SEP}0${SEP}403249161${SEP}47"
    KeyF        = "KeyF___403249161___F___win-70${SEP}0${SEP}403249161${SEP}33"
    KeyT        = "KeyT___403249161___T___win-84${SEP}0${SEP}403249161${SEP}20"
    KeyR        = "KeyR___403249161___R___win-82${SEP}0${SEP}403249161${SEP}19"
    KeyO        = "KeyO___403249161___O___win-79${SEP}0${SEP}403249161${SEP}24"
    KeyL        = "KeyL___403249161___L___win-76${SEP}0${SEP}403249161${SEP}38"
    KeyH        = "KeyH___403249161___H___win-72${SEP}0${SEP}403249161${SEP}35"
    # WoW keys with exact hardware scan codes
    WoW_M       = "KeyM___403249161___M___win-77${SEP}0${SEP}403249161${SEP}50"
    WoW_B       = "KeyB___403249161___B___win-66${SEP}0${SEP}403249161${SEP}48"
    WoW_C       = "KeyC___403249161___C___win-67${SEP}0${SEP}403249161${SEP}46"
    WoW_N       = "KeyN___403249161___N___win-78${SEP}0${SEP}403249161${SEP}49"
    WoW_P       = "KeyP___403249161___P___win-80${SEP}0${SEP}403249161${SEP}25"
    WoW_I       = "KeyI___403249161___I___win-73${SEP}0${SEP}403249161${SEP}23"
    WoW_ShiftJ  = "Shift+KeyJ___403249161___Shift+J___win-74${SEP}2${SEP}403249161${SEP}36"
    WoW_NumLock = "NumLock___403249161___NumLock___win-144${SEP}0${SEP}403249161${SEP}69"
    WoW_PrtScr  = "PrintScreen___403249161___PrintScreen___win-44${SEP}0${SEP}403249161${SEP}55"
    # Native WoW-compatible Ctrl+Alt+Shift keys (WoW on Windows drops F13-F24 natively; paired with MXCreativeDeck addon!)
    WoW_CAS1    = 'ControlOrCommand+AltOrOption+Shift+Digit1___67699721___Ctrl+Alt+Shift+1___'
    WoW_CAS2    = 'ControlOrCommand+AltOrOption+Shift+Digit2___67699721___Ctrl+Alt+Shift+2___'
    WoW_CAS3    = 'ControlOrCommand+AltOrOption+Shift+Digit3___67699721___Ctrl+Alt+Shift+3___'
    WoW_CAS4    = 'ControlOrCommand+AltOrOption+Shift+Digit4___67699721___Ctrl+Alt+Shift+4___'
    WoW_CAS5    = 'ControlOrCommand+AltOrOption+Shift+Digit5___67699721___Ctrl+Alt+Shift+5___'
    WoW_CAS6    = 'ControlOrCommand+AltOrOption+Shift+Digit6___67699721___Ctrl+Alt+Shift+6___'
    WoW_CAS7    = 'ControlOrCommand+AltOrOption+Shift+Digit7___67699721___Ctrl+Alt+Shift+7___'
    WoW_CAS8    = 'ControlOrCommand+AltOrOption+Shift+Digit8___67699721___Ctrl+Alt+Shift+8___'
    WoW_CAS9    = 'ControlOrCommand+AltOrOption+Shift+Digit9___67699721___Ctrl+Alt+Shift+9___'
    WoW_CAS0    = 'ControlOrCommand+AltOrOption+Shift+Digit0___67699721___Ctrl+Alt+Shift+0___'
    WoW_CASF1   = 'ControlOrCommand+AltOrOption+Shift+F1___67699721___Ctrl+Alt+Shift+F1___'
    WoW_CASF2   = 'ControlOrCommand+AltOrOption+Shift+F2___67699721___Ctrl+Alt+Shift+F2___'
    WoW_CASF3   = 'ControlOrCommand+AltOrOption+Shift+F3___67699721___Ctrl+Alt+Shift+F3___'
    WoW_CASF5   = 'ControlOrCommand+AltOrOption+Shift+F5___67699721___Ctrl+Alt+Shift+F5___'
    WoW_CASF6   = 'ControlOrCommand+AltOrOption+Shift+F6___67699721___Ctrl+Alt+Shift+F6___'
    WoW_CASF7   = 'ControlOrCommand+AltOrOption+Shift+F7___67699721___Ctrl+Alt+Shift+F7___'
    WoW_CASF8   = 'ControlOrCommand+AltOrOption+Shift+F8___67699721___Ctrl+Alt+Shift+F8___'
    WoW_CASF9   = 'ControlOrCommand+AltOrOption+Shift+F9___67699721___Ctrl+Alt+Shift+F9___'
    WoW_CASF10  = 'ControlOrCommand+AltOrOption+Shift+F10___67699721___Ctrl+Alt+Shift+F10___'
    WoW_CASF11  = 'ControlOrCommand+AltOrOption+Shift+F11___67699721___Ctrl+Alt+Shift+F11___'
    Shift1      = 'Shift+Digit1___67699721___Shift+1___'
    ShiftP      = 'Shift+KeyP___67699721___Shift+P___'
    AltZ        = 'AltOrOption+KeyZ___67699721___Alt+Z___'
    AltF10      = 'AltOrOption+F10___67699721___Alt+F10___'
    # Discord & Soundboard shortcuts
    CtrlShiftM  = 'ControlOrCommand+Shift+KeyM___67699721___Ctrl+Shift+M___'
    CtrlShiftD  = 'ControlOrCommand+Shift+KeyD___67699721___Ctrl+Shift+D___'
    CtrlShiftB  = 'ControlOrCommand+Shift+KeyB___67699721___Ctrl+Shift+B___'
    CtrlGrave   = 'ControlOrCommand+Backquote___67699721___Ctrl+`___'
    AltUp       = 'AltOrOption+ArrowUp___67699721___Alt+Up___'
    AltDown     = 'AltOrOption+ArrowDown___67699721___Alt+Down___'
    CtrlAltF1   = 'ControlOrCommand+AltOrOption+F1___67699721___Ctrl+Alt+F1___'
    CtrlAltF2   = 'ControlOrCommand+AltOrOption+F2___67699721___Ctrl+Alt+F2___'
    CtrlAltF3   = 'ControlOrCommand+AltOrOption+F3___67699721___Ctrl+Alt+F3___'
    CtrlAltF4   = 'ControlOrCommand+AltOrOption+F4___67699721___Ctrl+Alt+F4___'
    CtrlAltF5   = 'ControlOrCommand+AltOrOption+F5___67699721___Ctrl+Alt+F5___'
    CtrlAltF6   = 'ControlOrCommand+AltOrOption+F6___67699721___Ctrl+Alt+F6___'
    CtrlAltF10  = 'ControlOrCommand+AltOrOption+F10___67699721___Ctrl+Alt+F10___'
    CtrlAltF11  = 'ControlOrCommand+AltOrOption+F11___67699721___Ctrl+Alt+F11___'
    CtrlAltF12  = 'ControlOrCommand+AltOrOption+F12___67699721___Ctrl+Alt+F12___'
}

$P = @{
    Explore    = 'Explore this codebase and summarize its architecture, important entry points, and current risks. Do not change any files.'
    Explain    = 'Explain the currently relevant code and how its main components interact. Do not change any files.'
    Review     = 'Review the current changes for correctness, regressions, security issues, and missing tests. Do not modify files.'
    Optimize   = 'Identify the highest-impact performance improvements in this project, implement the safe improvements, and verify the result.'
    Refactor   = 'Refactor the relevant code to improve clarity and maintainability without changing behavior. Run appropriate verification afterward.'
    Tests      = 'Identify the most important missing tests, add meaningful coverage, and run the relevant test suite.'
    FixBug     = 'Investigate the current bug or failing behavior, determine the root cause, implement a fix, and verify it.'
    Security   = 'Audit the current changes and relevant code paths for security vulnerabilities, then fix and verify any concrete issues you find.'
    Compact    = 'Summarize and compact the current context while preserving the important requirements, decisions, and next steps.'
    GitStatus  = 'Inspect git status and summarize the current branch, staged changes, unstaged changes, and untracked files. Do not modify anything.'
    GitDiff    = 'Inspect the current git diff and summarize the intent, important changes, and possible problems. Do not modify files.'
    GitLog     = 'Review the recent git history and summarize the most important changes, themes, and any notable risks. Do not modify anything.'
    Commit     = 'Review the current changes, run relevant checks, and create a clear git commit for the completed work. Preserve unrelated user changes.'
    CreatePR   = 'Review and create a PR for this branch. Inspect the branch diff and recent commits, identify and fix any blocking correctness issues, run the relevant checks, then push the branch if needed and create the pull request with a concise title and a clear summary of the changes and verification performed. Preserve unrelated user changes and do not use destructive git commands.'
    Push       = 'Verify the current branch and its commits, then push it to its configured remote. Report any issue without using destructive git commands.'
}

$HomeAction = @{ name = 'Home'; label = 'Home'; symbol = 'home'; accent = '#94A3B8'; bg = '#141821'; type = 'home' }

# ==============================================================================
# 8 AUTO-SWITCHING APP PROFILES
# ==============================================================================
$AppSpecs = @(
    @{
        folder = 'Cursor'
        displayName = 'Cursor'
        processName = 'Cursor'
        accent = '#38BDF8'
        fullLogo = $HP.Cursor
        extraPlugins = @('DefaultWin', 'Cursor', 'AgentPad')
        pages = @(
            @{
                name = 'Core'
                keys = @(
                    @{ name = 'Live Agents'; nativeRef = $CURSOR_AGENTS }
                    @{ name = 'Create PR';   label = "Create PR";   logoPng = $HP.GitHub;  accent = '#A78BFA'; badge = 'PR';  type = 'prompt'; text = $P.CreatePR }
                    @{ name = 'Cmd Palette'; label = "Cmd Palette"; symbol = 'terminal';   accent = '#60A5FA'; type = 'key';    key = $K.CtrlShiftP }
                    @{ name = 'Prev Tab';    label = "Prev Tab";    symbol = 'prev';       accent = '#94A3B8'; type = 'key';    key = $K.CtrlPgUp }
                    @{ name = 'New Agent';   label = "New Agent";   logoPng = $HP.Cursor;  accent = '#22D3EE'; badge = 'NEW'; type = 'key';    key = $K.CtrlI }
                    @{ name = 'Next Tab';    label = "Next Tab";    symbol = 'next';       accent = '#94A3B8'; type = 'key';    key = $K.CtrlPgDn }
                    $HomeAction
                    @{ name = 'Review Code'; label = "Review";      symbol = 'check';      accent = '#34D399'; type = 'prompt'; text = $P.Review }
                    @{ name = 'AgentPad';    nativeRef = $AGENTPAD_WORKSPACE }
                )
            },
            @{
                name = 'Prompts'
                keys = @(
                    @{ name = 'Explore';     label = 'Explore';     symbol = 'search';     accent = '#38BDF8'; type = 'prompt'; text = $P.Explore }
                    @{ name = 'Explain';     label = 'Explain';     symbol = 'wow_book';   accent = '#60A5FA'; type = 'prompt'; text = $P.Explain }
                    @{ name = 'Voice';       label = 'Voice';       symbol = 'mic';        accent = '#F472B6'; type = 'key';    key = $K.WinH }
                    @{ name = 'Optimize';    label = 'Optimize';    symbol = 'bolt';       accent = '#FBBF24'; type = 'prompt'; text = $P.Optimize }
                    @{ name = 'Refactor';    label = 'Refactor';    symbol = 'wow_reload'; accent = '#A78BFA'; type = 'prompt'; text = $P.Refactor }
                    @{ name = 'Write Tests'; label = 'Tests';       symbol = 'check';      accent = '#34D399'; type = 'prompt'; text = $P.Tests }
                    $HomeAction
                    @{ name = 'Compact';     label = 'Compact';     symbol = 'minus';      accent = '#818CF8'; type = 'prompt'; text = $P.Compact }
                    @{ name = 'Security';    label = 'Security';    symbol = 'wow_shield'; accent = '#FB7185'; type = 'prompt'; text = $P.Security }
                )
            },
            @{
                name = 'Git'
                keys = @(
                    @{ name = 'Git Status';  label = 'Status';      logoPng = $WL.Git;     accent = '#F97316'; badge = 'ST';   type = 'prompt'; text = $P.GitStatus }
                    @{ name = 'Git Diff';    label = 'Diff';        logoPng = $WL.Git;     accent = '#FBBF24'; badge = 'DIFF'; type = 'prompt'; text = $P.GitDiff }
                    @{ name = 'Git Log';     label = 'Log';         logoPng = $WL.Git;     accent = '#60A5FA'; badge = 'LOG';  type = 'prompt'; text = $P.GitLog }
                    @{ name = 'Commit';      label = 'Commit';      logoPng = $WL.Git;     accent = '#34D399'; badge = 'CMT';  type = 'prompt'; text = $P.Commit }
                    @{ name = 'Create PR';   label = 'Create PR';   logoPng = $HP.GitHub;  accent = '#A78BFA'; badge = 'PR';   type = 'prompt'; text = $P.CreatePR }
                    @{ name = 'Push';        label = 'Push';        logoPng = $WL.Git;     accent = '#38BDF8'; badge = 'PUSH'; type = 'prompt'; text = $P.Push }
                    $HomeAction
                    @{ name = 'Quick Open';  label = 'Quick Open';  symbol = 'search';     accent = '#94A3B8'; type = 'key';    key = $K.CtrlP }
                    @{ name = 'Source Ctrl'; label = 'Git Panel';   logoPng = $WL.Git;     accent = '#F59E0B'; type = 'key';    key = $K.CtrlShiftG }
                )
            },
            @{
                name = 'Live Cursor'
                keys = @(
                    @{ name = 'Live Agents'; nativeRef = $CURSOR_AGENTS }
                    @{ name = 'New Session'; nativeRef = '$Cursor___Loupedeck.CursorPlugin.NewSessionCommand' }
                    @{ name = 'Voice Sess';  nativeRef = '$Cursor___Loupedeck.CursorPlugin.NewVoiceSessionCommand' }
                    @{ name = 'Prev Sess';   nativeRef = '$Cursor___Loupedeck.CursorPlugin.PreviousSessionCommand' }
                    @{ name = 'Mode';        nativeRef = '$Cursor___Loupedeck.CursorPlugin.ModeCommand' }
                    @{ name = 'Next Sess';   nativeRef = '$Cursor___Loupedeck.CursorPlugin.NextSessionCommand' }
                    @{ name = 'Model';       nativeRef = '$Cursor___Loupedeck.CursorPlugin.ModelCommand' }
                    @{ name = 'Accept All';  nativeRef = '$Cursor___Loupedeck.CursorPlugin.AcceptAllCommand' }
                    @{ name = 'Deny';        nativeRef = '$Cursor___Loupedeck.CursorPlugin.DenyCommand' }
                )
            },
            @{
                name = 'Monitor Live'
                keys = @(
                    @{ name = 'Agent 1'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___1' }
                    @{ name = 'Agent 2'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___2' }
                    @{ name = 'Agent 3'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___3' }
                    @{ name = 'Agent 4'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___4' }
                    @{ name = 'Agent 5'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___5' }
                    @{ name = 'Agent 6'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___6' }
                    @{ name = 'Agent 7'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___7' }
                    @{ name = 'Agent 8'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___8' }
                    @{ name = 'Agent 9'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___9' }
                )
            }
        )
    },
    @{
        folder = 'Antigravity'
        displayName = 'Antigravity'
        processName = 'Antigravity'
        accent = '#818CF8'
        ictIcon = $ICT.Antigravity
        extraPlugins = @('DefaultWin', 'AgentPad')
        pages = @(
            @{
                name = 'Core'
                keys = @(
                    @{ name = 'Agent Chat';  label = 'Agent Chat';  ictIcon = $ICT.Antigravity; accent = '#818CF8'; badge = 'AI'; type = 'key'; key = $K.CtrlL }
                    @{ name = 'Create PR';   label = 'Create PR';   logoPng = $HP.GitHub;  accent = '#A78BFA'; badge = 'PR';   type = 'prompt'; text = $P.CreatePR }
                    @{ name = 'Cmd Palette'; label = 'Cmd Palette'; symbol = 'terminal';   accent = '#60A5FA'; type = 'key';    key = $K.CtrlShiftP }
                    @{ name = 'Prev Tab';    label = 'Prev Tab';    symbol = 'prev';       accent = '#94A3B8'; type = 'key';    key = $K.CtrlPgUp }
                    @{ name = 'Quick Open';  label = 'Quick Open';  symbol = 'search';     accent = '#38BDF8'; type = 'key';    key = $K.CtrlP }
                    @{ name = 'Next Tab';    label = 'Next Tab';    symbol = 'next';       accent = '#94A3B8'; type = 'key';    key = $K.CtrlPgDn }
                    $HomeAction
                    @{ name = 'Review Code'; label = 'Review';      symbol = 'check';      accent = '#34D399'; type = 'prompt'; text = $P.Review }
                    @{ name = 'AgentPad';    nativeRef = $AGENTPAD_WORKSPACE }
                )
            },
            @{
                name = 'Prompts'
                keys = @(
                    @{ name = 'Explore';     label = 'Explore';     symbol = 'search';     accent = '#818CF8'; type = 'prompt'; text = $P.Explore }
                    @{ name = 'Explain';     label = 'Explain';     symbol = 'wow_book';   accent = '#60A5FA'; type = 'prompt'; text = $P.Explain }
                    @{ name = 'Voice';       label = 'Voice';       symbol = 'mic';        accent = '#F472B6'; type = 'key';    key = $K.WinH }
                    @{ name = 'Optimize';    label = 'Optimize';    symbol = 'bolt';       accent = '#FBBF24'; type = 'prompt'; text = $P.Optimize }
                    @{ name = 'Refactor';    label = 'Refactor';    symbol = 'wow_reload'; accent = '#A78BFA'; type = 'prompt'; text = $P.Refactor }
                    @{ name = 'Write Tests'; label = 'Tests';       symbol = 'check';      accent = '#34D399'; type = 'prompt'; text = $P.Tests }
                    $HomeAction
                    @{ name = 'Compact';     label = '/compact';    symbol = 'minus';      accent = '#38BDF8'; type = 'prompt'; text = '/compact' }
                    @{ name = 'Security';    label = 'Security';    symbol = 'wow_shield'; accent = '#FB7185'; type = 'prompt'; text = $P.Security }
                )
            },
            @{
                name = 'Git'
                keys = @(
                    @{ name = 'Git Status';  label = 'Status';      logoPng = $WL.Git;     accent = '#F97316'; badge = 'ST';   type = 'prompt'; text = $P.GitStatus }
                    @{ name = 'Git Diff';    label = 'Diff';        logoPng = $WL.Git;     accent = '#FBBF24'; badge = 'DIFF'; type = 'prompt'; text = $P.GitDiff }
                    @{ name = 'Git Log';     label = 'Log';         logoPng = $WL.Git;     accent = '#60A5FA'; badge = 'LOG';  type = 'prompt'; text = $P.GitLog }
                    @{ name = 'Commit';      label = 'Commit';      logoPng = $WL.Git;     accent = '#34D399'; badge = 'CMT';  type = 'prompt'; text = $P.Commit }
                    @{ name = 'Create PR';   label = 'Create PR';   logoPng = $HP.GitHub;  accent = '#A78BFA'; badge = 'PR';   type = 'prompt'; text = $P.CreatePR }
                    @{ name = 'Push';        label = 'Push';        logoPng = $WL.Git;     accent = '#38BDF8'; badge = 'PUSH'; type = 'prompt'; text = $P.Push }
                    $HomeAction
                    @{ name = 'Find Files';  label = 'Find Files';  symbol = 'search';     accent = '#94A3B8'; type = 'key';    key = $K.CtrlShiftF }
                    @{ name = 'Sidebar';     label = 'Sidebar';     symbol = 'sidebar';    accent = '#818CF8'; type = 'key';    key = $K.CtrlB }
                )
            },
            @{
                name = 'Monitor Live'
                keys = @(
                    @{ name = 'Agent 1'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___1' }
                    @{ name = 'Agent 2'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___2' }
                    @{ name = 'Agent 3'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___3' }
                    @{ name = 'Agent 4'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___4' }
                    @{ name = 'Agent 5'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___5' }
                    @{ name = 'Agent 6'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___6' }
                    @{ name = 'Agent 7'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___7' }
                    @{ name = 'Agent 8'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___8' }
                    @{ name = 'Agent 9'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___9' }
                )
            }
        )
    },
    @{
        folder = 'WindowsTerminal'
        displayName = 'Windows Terminal (Claude / Codex / OpenCode / agy)'
        processName = 'WindowsTerminal'
        accent = '#FB923C'
        fullLogo = $HP.Codex
        extraPlugins = @('DefaultWin', 'AgentPad')
        pages = @(
            @{
                name = 'AI Agents'
                keys = @(
                    @{ name = 'Claude Code'; label = '';            fullLogo = $HP.Claude; type = 'prompt'; text = 'claude' }
                    @{ name = 'Codex CLI';   label = '';            fullLogo = $HP.Codex;  type = 'prompt'; text = 'codex' }
                    @{ name = 'OpenCode';    label = '';            fullLogo = $WL.OpenCode; type = 'prompt'; text = 'opencode' }
                    @{ name = 'Antigravity'; label = '';            ictIcon = $ICT.Antigravity; accent = '#818CF8'; badge = 'CLI'; type = 'prompt'; text = 'agy' }
                    @{ name = 'New Tab';     label = 'New Tab';     symbol = 'plus';       accent = '#38BDF8'; type = 'key';    key = $K.CtrlShiftT }
                    @{ name = 'Next Tab';    label = 'Next Tab';    symbol = 'next';       accent = '#94A3B8'; type = 'key';    key = $K.CtrlTab }
                    $HomeAction
                    @{ name = 'Interrupt';   label = 'Stop';        symbol = 'stop';       accent = '#F87171'; type = 'key';    key = $K.CtrlC }
                    @{ name = 'AgentPad';    nativeRef = $AGENTPAD_WORKSPACE }
                )
            },
            @{
                name = 'Prompts'
                keys = @(
                    @{ name = 'Explore';     label = 'Explore';     symbol = 'search';     accent = '#38BDF8'; type = 'prompt'; text = $P.Explore }
                    @{ name = 'Explain';     label = 'Explain';     symbol = 'wow_book';   accent = '#60A5FA'; type = 'prompt'; text = $P.Explain }
                    @{ name = 'Review Code'; label = 'Review';      symbol = 'check';      accent = '#34D399'; type = 'prompt'; text = $P.Review }
                    @{ name = 'Optimize';    label = 'Optimize';    symbol = 'bolt';       accent = '#FBBF24'; type = 'prompt'; text = $P.Optimize }
                    @{ name = 'Refactor';    label = 'Refactor';    symbol = 'wow_reload'; accent = '#A78BFA'; type = 'prompt'; text = $P.Refactor }
                    @{ name = 'Write Tests'; label = 'Tests';       symbol = 'check';      accent = '#34D399'; type = 'prompt'; text = $P.Tests }
                    $HomeAction
                    @{ name = 'Fix Bug';     label = 'Fix Bug';     symbol = 'bug';        accent = '#F87171'; type = 'prompt'; text = $P.FixBug }
                    @{ name = 'Compact';     label = '/compact';    symbol = 'minus';      accent = '#818CF8'; type = 'prompt'; text = '/compact' }
                )
            },
            @{
                name = 'Git & Shell'
                keys = @(
                    @{ name = 'git status';  label = 'status';      logoPng = $WL.Git;     accent = '#F97316'; badge = 'ST';   type = 'prompt'; text = 'git status' }
                    @{ name = 'git diff';    label = 'diff';        logoPng = $WL.Git;     accent = '#FBBF24'; badge = 'DIFF'; type = 'prompt'; text = 'git diff --stat' }
                    @{ name = 'git log';     label = 'log';         logoPng = $WL.Git;     accent = '#60A5FA'; badge = 'LOG';  type = 'prompt'; text = 'git log -n 10 --oneline' }
                    @{ name = 'Commit';      label = 'Commit';      logoPng = $WL.Git;     accent = '#34D399'; badge = 'CMT';  type = 'prompt'; text = $P.Commit }
                    @{ name = 'Create PR';   label = 'Create PR';   logoPng = $HP.GitHub;  accent = '#A78BFA'; badge = 'PR';   type = 'prompt'; text = $P.CreatePR }
                    @{ name = 'Push';        label = 'Push';        logoPng = $WL.Git;     accent = '#38BDF8'; badge = 'PUSH'; type = 'prompt'; text = $P.Push }
                    $HomeAction
                    @{ name = 'Split Pane';  label = 'Split Pane';  symbol = 'sidebar';    accent = '#94A3B8'; type = 'key';    key = $K.AltShiftD }
                    @{ name = 'Voice';       label = 'Voice';       symbol = 'mic';        accent = '#F472B6'; type = 'key';    key = $K.WinH }
                )
            },
            @{
                name = 'Monitor Live'
                keys = @(
                    @{ name = 'Agent 1'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___1' }
                    @{ name = 'Agent 2'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___2' }
                    @{ name = 'Agent 3'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___3' }
                    @{ name = 'Agent 4'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___4' }
                    @{ name = 'Agent 5'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___5' }
                    @{ name = 'Agent 6'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___6' }
                    @{ name = 'Agent 7'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___7' }
                    @{ name = 'Agent 8'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___8' }
                    @{ name = 'Agent 9'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___9' }
                )
            }
        )
    },
    @{
        folder = 'pwsh'
        displayName = 'PowerShell (Claude / Codex / OpenCode / agy)'
        processName = 'pwsh'
        accent = '#38BDF8'
        ictIcon = $ICT.PowerShell
        extraPlugins = @('DefaultWin', 'AgentPad')
        pages = @(
            @{
                name = 'AI Agents'
                keys = @(
                    @{ name = 'Claude Code'; label = '';            fullLogo = $HP.Claude; type = 'prompt'; text = 'claude' }
                    @{ name = 'Codex CLI';   label = '';            fullLogo = $HP.Codex;  type = 'prompt'; text = 'codex' }
                    @{ name = 'OpenCode';    label = '';            fullLogo = $WL.OpenCode; type = 'prompt'; text = 'opencode' }
                    @{ name = 'Antigravity'; label = '';            ictIcon = $ICT.Antigravity; accent = '#818CF8'; badge = 'CLI'; type = 'prompt'; text = 'agy' }
                    @{ name = 'Fix Bug';     label = 'Fix Bug';     symbol = 'bug';        accent = '#F87171'; type = 'prompt'; text = $P.FixBug }
                    @{ name = 'Create PR';   label = 'Create PR';   logoPng = $HP.GitHub;  accent = '#A78BFA'; badge = 'PR';   type = 'prompt'; text = $P.CreatePR }
                    $HomeAction
                    @{ name = 'Interrupt';   label = 'Stop';        symbol = 'stop';       accent = '#F87171'; type = 'key';    key = $K.CtrlC }
                    @{ name = 'AgentPad';    nativeRef = $AGENTPAD_WORKSPACE }
                )
            },
            @{
                name = 'Prompts'
                keys = @(
                    @{ name = 'Explore';     label = 'Explore';     symbol = 'search';     accent = '#38BDF8'; type = 'prompt'; text = $P.Explore }
                    @{ name = 'Explain';     label = 'Explain';     symbol = 'wow_book';   accent = '#60A5FA'; type = 'prompt'; text = $P.Explain }
                    @{ name = 'Optimize';    label = 'Optimize';    symbol = 'bolt';       accent = '#FBBF24'; type = 'prompt'; text = $P.Optimize }
                    @{ name = 'Refactor';    label = 'Refactor';    symbol = 'wow_reload'; accent = '#A78BFA'; type = 'prompt'; text = $P.Refactor }
                    @{ name = 'Write Tests'; label = 'Tests';       symbol = 'check';      accent = '#34D399'; type = 'prompt'; text = $P.Tests }
                    @{ name = 'Commit';      label = 'Commit';      logoPng = $WL.Git;     accent = '#34D399'; badge = 'CMT';  type = 'prompt'; text = $P.Commit }
                    $HomeAction
                    @{ name = 'Compact';     label = '/compact';    symbol = 'minus';      accent = '#818CF8'; type = 'prompt'; text = '/compact' }
                    @{ name = 'Voice';       label = 'Voice';       symbol = 'mic';        accent = '#F472B6'; type = 'key';    key = $K.WinH }
                )
            },
            @{
                name = 'Monitor Live'
                keys = @(
                    @{ name = 'Agent 1'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___1' }
                    @{ name = 'Agent 2'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___2' }
                    @{ name = 'Agent 3'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___3' }
                    @{ name = 'Agent 4'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___4' }
                    @{ name = 'Agent 5'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___5' }
                    @{ name = 'Agent 6'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___6' }
                    @{ name = 'Agent 7'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___7' }
                    @{ name = 'Agent 8'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___8' }
                    @{ name = 'Agent 9'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___9' }
                )
            }
        )
    },
    @{
        folder = 'Grok Bot'
        displayName = 'Grok Bot'
        processName = 'Grok Bot'
        accent = '#E2E8F0'
        fullLogo = $HP.GrokBot
        extraPlugins = @('DefaultWin')
        pages = @(
            @{
                name = 'Core'
                keys = @(
                    @{ name = 'New Chat';    label = 'New Chat';    logoPng = $HP.GrokBot; accent = '#38BDF8'; badge = 'NEW'; type = 'key'; key = $K.CtrlN }
                    @{ name = 'Voice';       label = 'Voice';       symbol = 'mic';        accent = '#F472B6'; type = 'key'; key = $K.WinH }
                    @{ name = 'Search';      label = 'Search';      symbol = 'search';     accent = '#60A5FA'; type = 'key'; key = $K.CtrlK }
                    @{ name = 'Copy';        label = 'Copy';        symbol = 'copy';       accent = '#94A3B8'; type = 'key'; key = $K.CtrlC }
                    @{ name = 'Paste & Go';  label = 'Paste & Go';  symbol = 'bolt';       accent = '#34D399'; type = 'paste_enter' }
                    @{ name = 'Reload';      label = 'Reload';      symbol = 'wow_reload'; accent = '#94A3B8'; type = 'key'; key = $K.CtrlR }
                    $HomeAction
                    @{ name = 'Summarize';   label = 'Summarize';   symbol = 'chat';       accent = '#A78BFA'; type = 'prompt'; text = 'Summarize this concisely in bullet points with key takeaways and action items:' }
                    @{ name = 'Improve';     label = 'Improve';     symbol = 'wow_talents';accent = '#FBBF24'; type = 'prompt'; text = 'Improve clarity, tone, and structure of the text below while keeping my intent:' }
                )
            },
            @{
                name = 'Prompts'
                keys = @(
                    @{ name = 'To Spanish';  label = 'Spanish';     symbol = 'ES';         accent = '#38BDF8'; type = 'prompt'; text = 'Translate the following into natural Spanish:' }
                    @{ name = 'To English';  label = 'English';     symbol = 'EN';         accent = '#60A5FA'; type = 'prompt'; text = 'Translate the following into natural English:' }
                    @{ name = 'Explain';     label = 'Explain';     symbol = 'wow_book';   accent = '#34D399'; type = 'prompt'; text = 'Explain this clearly with concrete examples:' }
                    @{ name = 'Draft Reply'; label = 'Reply';       symbol = 'mail';       accent = '#A78BFA'; type = 'prompt'; text = 'Draft a concise, direct reply to this message:' }
                    @{ name = 'Brainstorm';  label = 'Ideas';       symbol = 'wow_talents';accent = '#FBBF24'; type = 'prompt'; text = 'Give me 5 sharp, non-obvious ideas or angles for this:' }
                    @{ name = 'Critique';    label = 'Critique';    symbol = 'wow_shield'; accent = '#F87171'; type = 'prompt'; text = 'Critique this constructively and call out weak spots or blind spots:' }
                    $HomeAction
                    @{ name = 'Select All';  label = 'Select All';  symbol = 'rect';       accent = '#94A3B8'; type = 'key';    key = $K.CtrlA }
                    @{ name = 'Reset Zoom';  label = '100%';        symbol = '1:1';        accent = '#94A3B8'; type = 'key';    key = $K.Ctrl0 }
                )
            }
        )
    },
    @{
        folder = 'Granola'
        displayName = 'Granola'
        processName = 'Granola'
        accent = '#4ADE80'
        logoPng = $WL.Granola
        extraPlugins = @('DefaultWin')
        pages = @(
            @{
                name = 'Meetings'
                keys = @(
                    @{ name = 'New Note';     label = 'New Note';   logoPng = $WL.Granola; accent = '#4ADE80'; badge = 'NEW'; type = 'key'; key = $K.CtrlN }
                    @{ name = 'Search';       label = 'Search';     symbol = 'search';     accent = '#38BDF8'; type = 'key'; key = $K.CtrlK }
                    @{ name = 'Voice';        label = 'Voice';      symbol = 'mic';        accent = '#F472B6'; type = 'key'; key = $K.WinH }
                    @{ name = 'Copy';         label = 'Copy';       symbol = 'copy';       accent = '#94A3B8'; type = 'key'; key = $K.CtrlC }
                    @{ name = 'Paste';        label = 'Paste';      symbol = 'chat';       accent = '#94A3B8'; type = 'key'; key = $K.CtrlV }
                    @{ name = 'Sidebar';      label = 'Sidebar';    symbol = 'sidebar';    accent = '#60A5FA'; type = 'key'; key = $K.CtrlB }
                    $HomeAction
                    @{ name = 'Action Items'; label = 'Actions';    symbol = 'check';      accent = '#FBBF24'; type = 'prompt'; text = 'List all action items with owner and deadline from this meeting.' }
                    @{ name = 'Follow-up';    label = 'Follow-up';  symbol = 'mail';       accent = '#A78BFA'; type = 'prompt'; text = 'Draft a concise follow-up email summarizing the decisions and next steps from this meeting.' }
                )
            },
            @{
                name = 'Notes & Sync'
                keys = @(
                    @{ name = 'Decisions';    label = 'Decisions';  symbol = 'check';      accent = '#4ADE80'; type = 'prompt'; text = 'Summarize the key decisions made in this meeting and their rationale.' }
                    @{ name = 'Risks';        label = 'Risks';      symbol = 'wow_shield'; accent = '#F87171'; type = 'prompt'; text = 'List all open questions, blockers, and risks raised in this meeting.' }
                    @{ name = 'Exec Summary'; label = 'Summary';    symbol = 'chat';       accent = '#38BDF8'; type = 'prompt'; text = 'Write a crisp 3-bullet executive summary of this meeting.' }
                    @{ name = 'Obsidian';     label = '';           logoPng = $WL.Obsidian; accent = '#A78BFA'; type = 'app'; exe = $EXE.Obsidian; workDir = (Split-Path -Parent $EXE.Obsidian) }
                    @{ name = 'Notion';       label = '';           logoPng = $WL.Notion;   accent = '#E2E8F0'; type = 'app'; exe = $EXE.Notion;   workDir = (Split-Path -Parent $EXE.Notion) }
                    @{ name = 'Undo';         label = 'Undo';       symbol = 'undo';       accent = '#94A3B8'; type = 'key'; key = $K.CtrlZ }
                    $HomeAction
                    @{ name = 'Select All';   label = 'Select All'; symbol = 'rect';       accent = '#94A3B8'; type = 'key'; key = $K.CtrlA }
                    @{ name = 'Reload';       label = 'Reload';     symbol = 'wow_reload'; accent = '#94A3B8'; type = 'key'; key = $K.CtrlR }
                )
            }
        )
    },
    @{
        folder = 'Pen'
        displayName = 'Pencil'
        processName = 'Pen'
        accent = '#F472B6'
        exeIcon = $EXE.Pencil
        extraPlugins = @('DefaultWin')
        pages = @(
            @{
                name = 'Canvas Tools'
                keys = @(
                    @{ name = 'Select';       label = 'Select';     symbol = 'cursor_ptr'; accent = '#E2E8F0'; type = 'key'; key = $K.KeyV }
                    @{ name = 'Frame';        label = 'Frame';      symbol = 'frame';      accent = '#38BDF8'; type = 'key'; key = $K.KeyF }
                    @{ name = 'Text';         label = 'Text';       symbol = 'T';          accent = '#F472B6'; type = 'key'; key = $K.KeyT }
                    @{ name = 'Rectangle';    label = 'Rect';       symbol = 'rect';       accent = '#A78BFA'; type = 'key'; key = $K.KeyR }
                    @{ name = 'Ellipse';      label = 'Ellipse';    symbol = 'ellipse';    accent = '#34D399'; type = 'key'; key = $K.KeyO }
                    @{ name = 'Line';         label = 'Line';       symbol = 'line';       accent = '#FBBF24'; type = 'key'; key = $K.KeyL }
                    $HomeAction
                    @{ name = 'Hand Pan';     label = 'Pan';        symbol = 'run';        accent = '#94A3B8'; type = 'key'; key = $K.KeyH }
                    @{ name = 'Zoom Fit';     label = 'Zoom Fit';   symbol = 'search';     accent = '#60A5FA'; type = 'key'; key = $K.Shift1 }
                )
            },
            @{
                name = 'Edit & Zoom'
                keys = @(
                    @{ name = 'Undo';         label = 'Undo';       symbol = 'undo';       accent = '#94A3B8'; type = 'key'; key = $K.CtrlZ }
                    @{ name = 'Redo';         label = 'Redo';       symbol = 'redo';       accent = '#94A3B8'; type = 'key'; key = $K.CtrlShiftZ }
                    @{ name = 'Duplicate';    label = 'Duplicate';  symbol = 'copy';       accent = '#38BDF8'; type = 'key'; key = $K.CtrlD }
                    @{ name = 'Group';        label = 'Group';      symbol = 'frame';      accent = '#A78BFA'; type = 'key'; key = $K.CtrlG }
                    @{ name = 'Ungroup';      label = 'Ungroup';    symbol = 'wow_cross';  accent = '#FBBF24'; type = 'key'; key = $K.CtrlShiftG }
                    @{ name = 'Cmd Palette';  label = 'Palette';    symbol = 'terminal';   accent = '#F472B6'; type = 'key'; key = $K.CtrlK }
                    $HomeAction
                    @{ name = 'Zoom In';      label = 'Zoom In';    symbol = 'plus';       accent = '#34D399'; type = 'key'; key = $K.CtrlEqual }
                    @{ name = 'Zoom Out';     label = 'Zoom Out';   symbol = 'minus';      accent = '#F87171'; type = 'key'; key = $K.CtrlMinus }
                )
            }
        )
    },
    @{
        folder = 'Wow'
        displayName = 'World of Warcraft'
        processName = 'Wow'
        accent = '#F59E0B'
        exeIcon = $EXE.WoW
        extraPlugins = @('DefaultWin')
        pages = @(
            @{
                name = 'Personaje & UI'
                keys = @(
                    @{ name = 'Montura';       label = 'Montura';     symbol = 'wow_mount';   accent = '#FBBF24'; bg = '#15120C'; badge = 'MNT'; rpgFrame = $true; type = 'key'; key = $K.WoW_CAS1 }
                    @{ name = 'Piedra Hogar';  label = 'Hogar';       symbol = 'wow_hearth';  accent = '#38BDF8'; bg = '#0D141C'; badge = 'HS';  rpgFrame = $true; type = 'key'; key = $K.WoW_CAS2 }
                    @{ name = 'Mapa';          label = 'Mapa';        symbol = 'wow_map';     accent = '#F59E0B'; bg = '#15120C'; badge = 'M';   rpgFrame = $true; type = 'key'; key = $K.WoW_M }
                    @{ name = 'Bolsas';        label = 'Bolsas';      symbol = 'wow_bag';     accent = '#D97706'; bg = '#16110B'; badge = 'B';   rpgFrame = $true; type = 'key'; key = $K.WoW_B }
                    @{ name = 'Personaje';     label = 'Personaje';   symbol = 'wow_shield';  accent = '#60A5FA'; bg = '#0E131D'; badge = 'C';   rpgFrame = $true; type = 'key'; key = $K.WoW_C }
                    @{ name = 'Talentos';      label = 'Talentos';    symbol = 'wow_talents'; accent = '#C084FC'; bg = '#150F1D'; badge = 'N';   rpgFrame = $true; type = 'key'; key = $K.WoW_N }
                    @{ name = 'Diario';        label = 'Diario';      symbol = 'wow_book';    accent = '#EAB308'; bg = '#15130B'; badge = 'SJ';  rpgFrame = $true; type = 'key'; key = $K.WoW_ShiftJ }
                    @{ name = 'Grupo LFG';     label = 'Grupo / M+';  symbol = 'wow_group';   accent = '#43BB8F'; bg = '#0C1713'; badge = 'I';   rpgFrame = $true; type = 'key'; key = $K.WoW_I }
                    @{ name = 'Ocultar UI';    label = 'Foto UI';     symbol = 'camera';      accent = '#F387A1'; bg = '#181014'; badge = 'AZ';  rpgFrame = $true; type = 'key'; key = $K.AltZ }
                )
            },
            @{
                name = 'Raid & M+'
                keys = @(
                    @{ name = 'Ready Check';   label = 'Ready';       symbol = 'wow_ready';  accent = '#43BB8F'; bg = '#0C1713'; badge = 'RDY'; rpgFrame = $true; type = 'key'; key = $K.WoW_CAS3 }
                    @{ name = 'Pull 10s';      label = 'Pull 10s';    symbol = 'wow_pull';   accent = '#F59E0B'; bg = '#17120A'; badge = '10S'; rpgFrame = $true; type = 'key'; key = $K.WoW_CAS4 }
                    @{ name = 'Reload UI';     label = 'Reload UI';   symbol = 'wow_reload'; accent = '#5BB2D1'; bg = '#0D151A'; badge = 'RL';  rpgFrame = $true; type = 'key'; key = $K.WoW_CAS5 }
                    @{ name = 'Obj Calavera';  label = 'Calavera';    symbol = 'wow_skull';  accent = '#F7F8F8'; bg = '#141417'; badge = 'TM8'; rpgFrame = $true; type = 'key'; key = $K.WoW_CAS6 }
                    @{ name = 'Obj Cruz';      label = 'Cruz';        symbol = 'wow_cross';  accent = '#E5485D'; bg = '#1B0E11'; badge = 'TM7'; rpgFrame = $true; type = 'key'; key = $K.WoW_CAS7 }
                    @{ name = 'Obj Luna';      label = 'Luna CC';     symbol = 'wm_moon';    accent = '#93C5FD'; bg = '#0E1420'; badge = 'TM5'; rpgFrame = $true; type = 'key'; key = $K.WoW_CAS8 }
                    @{ name = 'Quitar Marca';  label = 'Sin Marca';   symbol = 'wm_clear';   accent = '#8B8D93'; bg = '#131316'; badge = 'CLR'; rpgFrame = $true; type = 'key'; key = $K.WoW_CAS9 }
                    @{ name = 'Hero / Lust';   label = 'Hero / BL';   symbol = 'wow_lust';   accent = '#F387A1'; bg = '#1A0F14'; badge = 'BL';  rpgFrame = $true; type = 'key'; key = $K.WoW_CAS0 }
                    @{ name = 'Pocion / HS';   label = 'Pocion';      symbol = 'wow_potion'; accent = '#E5485D'; bg = '#1B0E11'; badge = 'POT'; rpgFrame = $true; type = 'key'; key = $K.WoW_CASF11 }
                )
            },
            @{
                name = 'Suelo (World Markers)'
                keys = @(
                    @{ name = 'Suelo Azul';      label = 'Cuadrado';   symbol = 'wm_square';   accent = '#38BDF8'; bg = '#0C161F'; badge = 'WM1'; rpgFrame = $true; type = 'key'; key = $K.WoW_CASF1 }
                    @{ name = 'Suelo Verde';     label = 'Triangulo';  symbol = 'wm_triangle'; accent = '#43BB8F'; bg = '#0C1713'; badge = 'WM2'; rpgFrame = $true; type = 'key'; key = $K.WoW_CASF2 }
                    @{ name = 'Suelo Morado';    label = 'Rombo';      symbol = 'wm_diamond';  accent = '#C084FC'; bg = '#160F1F'; badge = 'WM3'; rpgFrame = $true; type = 'key'; key = $K.WoW_CASF3 }
                    @{ name = 'Suelo Rojo';      label = 'Cruz';       symbol = 'wow_cross';   accent = '#E5485D'; bg = '#1B0E11'; badge = 'WM4'; rpgFrame = $true; type = 'key'; key = $K.WoW_CASF5 }
                    @{ name = 'Suelo Amarillo';  label = 'Estrella';   symbol = 'wm_star';     accent = '#FACC15'; bg = '#18150A'; badge = 'WM5'; rpgFrame = $true; type = 'key'; key = $K.WoW_CASF6 }
                    @{ name = 'Suelo Naranja';   label = 'Circulo';    symbol = 'wm_circle';   accent = '#FB923C'; bg = '#19120B'; badge = 'WM6'; rpgFrame = $true; type = 'key'; key = $K.WoW_CASF7 }
                    @{ name = 'Suelo Luna';      label = 'Luna';       symbol = 'wm_moon';     accent = '#93C5FD'; bg = '#0E1420'; badge = 'WM7'; rpgFrame = $true; type = 'key'; key = $K.WoW_CASF8 }
                    @{ name = 'Suelo Calavera';  label = 'Calavera';   symbol = 'wow_skull';   accent = '#F7F8F8'; bg = '#141417'; badge = 'WM8'; rpgFrame = $true; type = 'key'; key = $K.WoW_CASF9 }
                    @{ name = 'Limpiar Suelo';   label = 'Limpiar';    symbol = 'wm_clear';    accent = '#F387A1'; bg = '#1A0F14'; badge = 'CLR'; rpgFrame = $true; type = 'key'; key = $K.WoW_CASF10 }
                )
            },
            @{
                name = 'Discord & Sound'
                keys = @(
                    @{ name = 'Discord Mute';       label = 'Mute Mic';    symbol = 'mic';        accent = '#5865F2'; bg = '#111113'; type = 'key'; key = $K.CtrlAltF10 }
                    @{ name = 'Discord Deafen';     label = 'Deafen';      symbol = 'deafen';     accent = '#F5B74F'; bg = '#111113'; type = 'key'; key = $K.CtrlAltF11 }
                    @{ name = 'Discord Hangup';     label = 'Colgar';      symbol = 'hangup';     accent = '#E5485D'; bg = '#111113'; type = 'key'; key = $K.CtrlAltF12 }
                    @{ name = 'Soundboard Overlay'; label = 'Soundboard';  symbol = 'soundboard'; accent = '#5BB2D1'; bg = '#111113'; type = 'key'; key = $K.CtrlGrave }
                    @{ name = 'Maricarmen Sound';   label = 'Maricarmen!'; symbol = 'maricarmen'; accent = '#F387A1'; bg = '#111113'; badge = 'SFX'; type = 'key'; key = $K.CtrlAltF1 }
                    @{ name = 'Sound 2';            label = 'Sound 2';     symbol = 'soundboard'; accent = '#8E81E9'; bg = '#111113'; badge = '2';   type = 'key'; key = $K.CtrlAltF2 }
                    @{ name = 'Sound 3';            label = 'Sound 3';     symbol = 'soundboard'; accent = '#43BB8F'; bg = '#111113'; badge = '3';   type = 'key'; key = $K.CtrlAltF3 }
                    @{ name = 'Play Pause';         nativeRef = '$DefaultWin___MediaPlayPause' }
                    @{ name = 'Open Discord';       label = '';            logoPng = $WL.Discord; accent = '#5865F2'; bg = '#111113'; type = 'app'; exe = $EXE.Discord; args = '--processStart Discord.exe'; workDir = (Split-Path -Parent $EXE.Discord) }
                )
            },
            @{
                name = 'Tools & Web'
                keys = @(
                    @{ name = 'Wowhead';      label = '';           fullLogo = $WL.Wowhead;      type = 'url'; url = 'https://www.wowhead.com' }
                    @{ name = 'Raider.IO';    label = '';           logoPng  = $WL.RaiderIO;     accent = '#F5B74F'; bg = '#111113'; type = 'url'; url = 'https://raider.io' }
                    @{ name = 'WarcraftLogs'; label = '';           logoPng  = $WL.WarcraftLogs; accent = '#8B8D93'; bg = '#111113'; type = 'url'; url = 'https://www.warcraftlogs.com' }
                    @{ name = 'Murlok.io';    label = '';           logoPng  = $WL.Murlok;       accent = '#43BB8F'; bg = '#111113'; type = 'url'; url = 'https://murlok.io' }
                    @{ name = 'Raidbots';     label = '';           fullLogo = $WL.Raidbots;     type = 'url'; url = 'https://www.raidbots.com' }
                    @{ name = 'CurseForge';   label = '';           exeIcon  = $EXE.CurseForge;  accent = '#F97316'; bg = '#111113'; type = 'app'; exe = $EXE.CurseForge; workDir = (Split-Path -Parent $EXE.CurseForge) }
                    $HomeAction
                    @{ name = 'Mute Vol';     nativeRef = '$DefaultWin___ResetVolume' }
                    @{ name = 'Clip NVIDIA';  label = '';           logoPng  = $WL.Nvidia;       accent = '#43BB8F'; bg = '#111113'; badge = 'CLIP'; type = 'key'; key = $K.AltF10 }
                )
            }
        )
    },
    @{
        folder = 'Discord'
        displayName = 'Discord'
        processName = 'Discord'
        accent = '#5865F2'
        logoPng = $WL.Discord
        extraPlugins = @('DefaultWin')
        pages = @(
            @{
                name = 'Voz & Call'
                keys = @(
                    @{ name = 'Mute Mic';      label = 'Mute Mic';    symbol = 'mic';        accent = '#5865F2'; bg = '#121426'; type = 'key'; key = $K.CtrlShiftM }
                    @{ name = 'Deafen';        label = 'Deafen';      symbol = 'deafen';     accent = '#F59E0B'; bg = '#1A150D'; type = 'key'; key = $K.CtrlShiftD }
                    @{ name = 'Colgar';        label = 'Colgar';      symbol = 'hangup';     accent = '#EF4444'; bg = '#1F1012'; type = 'key'; key = $K.CtrlAltF12 }
                    @{ name = 'Soundboard';    label = 'Soundboard';  symbol = 'soundboard'; accent = '#38BDF8'; bg = '#0F1824'; type = 'key'; key = $K.CtrlShiftB }
                    @{ name = 'Maricarmen!';   label = 'Maricarmen!'; symbol = 'maricarmen'; accent = '#F472B6'; bg = '#22101C'; badge = 'SFX'; type = 'key'; key = $K.CtrlAltF1 }
                    @{ name = 'Quick Switch';  label = 'Buscar';      symbol = 'search';     accent = '#818CF8'; bg = '#131524'; type = 'key'; key = $K.CtrlK }
                    $HomeAction
                    @{ name = 'Canal Prev';    label = 'Canal Ant';   symbol = 'prev';       accent = '#94A3B8'; bg = '#141821'; type = 'key'; key = $K.AltUp }
                    @{ name = 'Canal Next';    label = 'Canal Sig';   symbol = 'next';       accent = '#94A3B8'; bg = '#141821'; type = 'key'; key = $K.AltDown }
                )
            },
            @{
                name = 'Soundboard'
                keys = @(
                    @{ name = 'Maricarmen!';   label = 'Maricarmen!'; symbol = 'maricarmen'; accent = '#F472B6'; bg = '#22101C'; badge = '1'; type = 'key'; key = $K.CtrlAltF1 }
                    @{ name = 'Sound 2';       label = 'Sound 2';     symbol = 'soundboard'; accent = '#38BDF8'; bg = '#0F1824'; badge = '2'; type = 'key'; key = $K.CtrlAltF2 }
                    @{ name = 'Sound 3';       label = 'Sound 3';     symbol = 'soundboard'; accent = '#34D399'; bg = '#0E1B16'; badge = '3'; type = 'key'; key = $K.CtrlAltF3 }
                    @{ name = 'Sound 4';       label = 'Sound 4';     symbol = 'soundboard'; accent = '#FBBF24'; bg = '#1B160C'; badge = '4'; type = 'key'; key = $K.CtrlAltF4 }
                    @{ name = 'Sound 5';       label = 'Sound 5';     symbol = 'soundboard'; accent = '#A78BFA'; bg = '#161121'; badge = '5'; type = 'key'; key = $K.CtrlAltF5 }
                    @{ name = 'Sound 6';       label = 'Sound 6';     symbol = 'soundboard'; accent = '#FB7185'; bg = '#1E1115'; badge = '6'; type = 'key'; key = $K.CtrlAltF6 }
                    $HomeAction
                    @{ name = 'Abrir Panel';   label = 'Soundboard';  symbol = 'soundboard'; accent = '#5865F2'; bg = '#121426'; type = 'key'; key = $K.CtrlShiftB }
                    @{ name = 'Mute Audio';    nativeRef = '$DefaultWin___ResetVolume' }
                )
            }
        )
    }
)

$AppsStageDir = Join-Path $StageDir 'Applications'
$Lp5StageDir = Join-Path $StageDir 'lp5'
New-Item -ItemType Directory -Force -Path $AppsStageDir, $Lp5StageDir | Out-Null

foreach ($app in $AppSpecs) {
    $appFolder = $app.folder
    $appDir = Join-Path $AppsStageDir $appFolder
    $profileId = New-DeterministicGuid "profile-$appFolder"
    $wsId = New-DeterministicGuid "ws-$appFolder"
    $pkgId = New-DeterministicGuid "pkg-$appFolder"
    $profileDir = Join-Path (Join-Path $appDir 'Profiles') $profileId
    New-Item -ItemType Directory -Force -Path $profileDir, (Join-Path $profileDir 'metadata') | Out-Null

    $appIconBytes = New-KeyIconPng `
        -Label '' `
        -Symbol $app.displayName.Substring(0, [Math]::Min(2, $app.displayName.Length)).ToUpper() `
        -AccentHex $app.accent `
        -FullBleedLogo $(if ($app.fullLogo) { $app.fullLogo } else { '' }) `
        -LogoPng $(if ($app.logoPng) { $app.logoPng } else { '' }) `
        -ExeIcon $(if ($app.exeIcon) { $app.exeIcon } else { '' }) `
        -IctIcon $(if ($app.ictIcon) { $app.ictIcon } else { '' })
    [System.IO.File]::WriteAllBytes((Join-Path $appDir 'ApplicationIcon.png'), $appIconBytes)
    [System.IO.File]::WriteAllBytes((Join-Path $profileDir 'ApplicationIcon.png'), $appIconBytes)

    $appInfo = [ordered]@{
        '$type' = 'Loupedeck.Service.SupportedApplicationInfo, LoupedeckService'
        name = $appFolder
        displayName = $app.displayName
        description = $null
        deviceType = 'Loupedeck70'
        nativePluginName = $null
        hasNativePlugin = $false
        processOrBundleName = $app.processName
        modes = @(
            [ordered]@{
                '$type' = 'Loupedeck.Service.ApplicationMode, LoupedeckService'
                name = 'main'
                parentModeName = $null
                displayName = 'Main'
            }
        )
        defaultProfileName = $profileId
        isEnabled = $true
    }
    Write-Utf8 (Join-Path $appDir 'ApplicationInfo.json') ($appInfo | ConvertTo-Json -Depth 10)

    $pressPages = New-Object System.Collections.ArrayList
    $macroCommands = New-Object System.Collections.ArrayList
    $pageIdx = 0
    foreach ($pg in $app.pages) {
        $pageId = New-DeterministicGuid "page-$appFolder-$pageIdx"
        $controls = New-Object System.Collections.ArrayList
        for ($c = 0; $c -lt 9; $c++) {
            $kDef = $pg.keys[$c]
            if ($kDef.nativeRef) {
                [void]$controls.Add([ordered]@{
                    '$type' = 'Loupedeck.Service.Devices.Loupedeck7Devices.ProfileLayoutControl7, LoupedeckService'
                    controlId = $c
                    pressAction = $kDef.nativeRef
                    rotateAction = $null
                })
            } else {
                $spec = New-MacroSpec "$appFolder-p$pageIdx-k$c-$($kDef.name)" $kDef
                [void]$macroCommands.Add($spec.Macro)
                Write-ActionIconFiles $profileDir $spec.MacroId $spec.PngBytes
                [void]$controls.Add([ordered]@{
                    '$type' = 'Loupedeck.Service.Devices.Loupedeck7Devices.ProfileLayoutControl7, LoupedeckService'
                    controlId = $c
                    pressAction = $spec.ActionRef
                    rotateAction = $null
                })
            }
        }
        [void]$pressPages.Add([ordered]@{
            '$type' = 'Loupedeck.Service.Devices.Loupedeck7Devices.ProfileLayoutPage7, LoupedeckService'
            name = $pageId
            displayName = $pg.name
            description = $null
            controls = @($controls)
        })
        $pageIdx++
    }

    $nowUtc = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffffffZ')
    $profileInfo = [ordered]@{
        '$type' = 'Loupedeck.Service.ApplicationProfile, LoupedeckService'
        name = $profileId
        profileFlags = 'None'
        displayName = "$($app.displayName) Workflow"
        description = "Custom workflow profile for $($app.displayName)"
        deviceType = 'Loupedeck70'
        applicationName = $appFolder
        nativePluginName = $null
        hasNativePlugin = $false
        additionalNativePluginNames = @($app.extraPlugins)
        lastModifiedTimeUtc = $nowUtc
        profileSettings = [ordered]@{
            '$type' = 'Loupedeck.DictionaryNoCase`1[[System.String, System.Private.CoreLib]], PluginApi'
        }
        actionImages90 = $null
        actionImages60 = $null
        wheelImages = $null
        actionColors = $null
        layout = [ordered]@{
            '$type' = 'Loupedeck.Service.Devices.Loupedeck7Devices.ProfileLayout7, LoupedeckService'
            deviceType = 'Loupedeck70'
            profileFlags = 'None'
            layoutModes = @(
                [ordered]@{
                    '$type' = 'Loupedeck.Service.Devices.Loupedeck7Devices.ProfileLayoutMode7, LoupedeckService'
                    deviceType = 'Loupedeck70'
                    modeName = 'main'
                    parentModeName = $null
                    actions = $null
                    dynamicButtonPages = $null
                    dynamicEncoderPages = $null
                    workspaces = @(
                        [ordered]@{
                            '$type' = 'Loupedeck.Service.Devices.Loupedeck7Devices.ProfileLayoutWorkspace7, LoupedeckService'
                            name = $wsId
                            displayName = 'Workspace 1'
                            description = $null
                            pressPages = @($pressPages)
                            rotatePages = @()
                        }
                    )
                    homeWorkspaceName = $wsId
                }
            )
            folderPages = @()
        }
        macroCommands = @($macroCommands)
        macroAdjustments = @()
        profileCommands = @()
        profileAdjustments = @()
        conversionHistory = $null
        packageName = $pkgId
        packageVersion = '1.0.0.3'
        profileActions = @()
    }
    Write-Utf8 (Join-Path $profileDir 'ProfileInfo.json') ($profileInfo | ConvertTo-Json -Depth 20)
    Write-Utf8 (Join-Path $profileDir 'metadata\LoupedeckPackage.yaml') "type: Profile5`r`nname: $pkgId`r`ndisplayName: $($app.displayName) Workflow`r`nversion: 1.0.0.3`r`n"
    Write-Utf8 (Join-Path $profileDir 'metadata\AdvancedInfo.json') "{`r`n    `"additionalPluginNames`": []`r`n}"

    $safeName = ($appFolder -replace '[^A-Za-z0-9_-]', '')
    $lp5Path = Join-Path $Lp5StageDir "$safeName-Keypad.lp5"
    if (Test-Path $lp5Path) { Remove-Item -Force $lp5Path }
    [System.IO.Compression.ZipFile]::CreateFromDirectory($profileDir, $lp5Path)
    Write-Host "Built profile: $($app.displayName) -> $lp5Path"
}

# ==============================================================================
# DEFAULT GENERAL PROFILE (@_defaultwin) — 5 PAGES, ORIGINAL HOME + ALL REAL LOGOS!
# Page 1: Home (Original Music & System controls: Prev / Play / Next / Mute / Vol / Emoji / Logi / Screenshot / Explorer)
# Page 2: Apps (Firefox, Notion, Obsidian, Granola, Pencil, Gmail, Spotify, Discord, YouTube)
# Page 3: Agentes (Claude, Codex, Antigravity, Cursor, Grok Bot, agy CLI, OpenCode, GitHub, AgentPad Live)
# Page 4: Videojuegos y tal (Battle.net, WoW, Overwatch, Hearthstone, CurseForge, Spotify, Discord, NVIDIA, YouTube)
# Page 5: Monitor Live (AgentPad 9 live slots directly — retamal.xyz v3 Signal Pink)
# ==============================================================================
$defFolder = '@_defaultwin'
$defProfileId = '3A411F6A2BF9486EABAFADFD26B063CB'
$defDir = Join-Path $AppsStageDir $defFolder
$defProfDir = Join-Path (Join-Path $defDir 'Profiles') $defProfileId
New-Item -ItemType Directory -Force -Path $defProfDir, (Join-Path $defProfDir 'metadata') | Out-Null

$LogiOptionsIct = if ($BackupIconsDir) { Join-Path $BackupIconsDir '$@Generic___@Macro___6973C7EB2C71468ABC82C88F49882625.ict' } else { '' }
$LogiOptionsExe = 'C:\Program Files\LogiOptionsPlus\logioptionsplus.exe'

$DefPageSpecs = @(
    @{
        id = '9F1D2717281A456F92813D569DFD2E9B'
        name = 'Home'
        keys = @(
            @{ name = 'Prev Track';   nativeRef = '$DefaultWin___MediaPrevTrack' }
            @{ name = 'Play Pause';   nativeRef = '$DefaultWin___MediaPlayPause' }
            @{ name = 'Next Track';   nativeRef = '$DefaultWin___MediaNextTrack' }
            @{ name = 'Mute Vol';     nativeRef = '$DefaultWin___ResetVolume' }
            @{ name = 'Volume';       nativeRef = "`$@Generic___`@AdjustmentAsCommand___`$DefaultWin${SEP}Volume" }
            @{ name = 'Emoji';        nativeRef = '$DefaultWin___WindowsEmoji' }
            @{ name = 'Logi Options+';label = ''; ictIcon = $LogiOptionsIct; exeIcon = $LogiOptionsExe; accent = '#F387A1'; bg = '#111113'; type = 'app'; exe = $LogiOptionsExe; workDir = 'C:\Program Files\LogiOptionsPlus' }
            @{ name = 'Screenshot';   nativeRef = '$DefaultWin___WindowsScreenshot' }
            @{ name = 'Explorer';     nativeRef = '$DefaultWin___WindowsExplorer' }
        )
    },
    @{
        id = (New-DeterministicGuid 'default-v5-page-apps')
        name = 'Apps'
        keys = @(
            @{ name = 'Firefox';      label = ''; logoPng = $WL.Firefox;  accent = '#FB923C'; bg = '#151218'; type = 'app'; exe = 'shell:AppsFolder\Mozilla.Firefox_n80bbvh6b1yt2!App' }
            @{ name = 'Notion';       label = ''; logoPng = $WL.Notion;   accent = '#E2E8F0'; bg = '#14161C'; type = 'app'; exe = $EXE.Notion;   workDir = (Split-Path -Parent $EXE.Notion) }
            @{ name = 'Obsidian';     label = ''; logoPng = $WL.Obsidian; accent = '#A78BFA'; bg = '#161221'; type = 'app'; exe = $EXE.Obsidian; workDir = (Split-Path -Parent $EXE.Obsidian) }
            @{ name = 'Granola';      label = ''; logoPng = $WL.Granola;  accent = '#4ADE80'; bg = '#111A14'; type = 'app'; exe = $EXE.Granola;  workDir = (Split-Path -Parent $EXE.Granola) }
            @{ name = 'Pencil';       label = ''; exeIcon = $EXE.Pencil;  accent = '#F387A1'; bg = '#1B1118'; type = 'app'; exe = $EXE.Pencil;   workDir = (Split-Path -Parent $EXE.Pencil) }
            @{ name = 'Gmail';        label = ''; logoPng = $WL.Gmail;    accent = '#F87171'; bg = '#1A1214'; type = 'url'; url = 'https://gmail.com' }
            @{ name = 'Spotify';      label = ''; logoPng = $WL.Spotify;  accent = '#43BB8F'; bg = '#0E1A12'; type = 'app'; exe = 'shell:AppsFolder\SpotifyAB.SpotifyMusic_zpdnekdrzrea0!Spotify' }
            @{ name = 'Discord';      label = ''; logoPng = $WL.Discord;  accent = '#5865F2'; bg = '#121426'; type = 'app'; exe = $EXE.Discord; args = '--processStart Discord.exe'; workDir = (Split-Path -Parent $EXE.Discord) }
            @{ name = 'AgentPad Live'; nativeRef = $AGENTPAD_WORKSPACE }
        )
    },
    @{
        id = 'C97BE591ACFB4E44B84E0B4CD6CE8E16'
        name = 'Agentes'
        keys = @(
            @{ name = 'Claude Code';  label = ''; fullLogo = $HP.Claude;  type = 'app'; exe = $EXE.WT; args = "-d `"$HomeDir`" pwsh -NoExit -Command claude"; workDir = $HomeDir }
            @{ name = 'Codex';        label = ''; fullLogo = $HP.Codex;   type = 'app'; exe = $EXE.WT; args = "-d `"$HomeDir`" pwsh -NoExit -Command codex";  workDir = $HomeDir }
            @{ name = 'Antigravity';  label = ''; ictIcon  = $ICT.Antigravity; exeIcon = $EXE.Antigravity; accent = '#818CF8'; bg = '#121320'; type = 'app'; exe = $EXE.Antigravity; workDir = (Split-Path -Parent $EXE.Antigravity) }
            @{ name = 'Cursor';       label = ''; fullLogo = $HP.Cursor;  type = 'app'; exe = $EXE.Cursor;  workDir = (Split-Path -Parent $EXE.Cursor) }
            @{ name = 'Grok Bot';     label = ''; fullLogo = $HP.GrokBot; type = 'app'; exe = $EXE.GrokBot; workDir = (Split-Path -Parent $EXE.GrokBot) }
            @{ name = 'agy CLI';      label = ''; ictIcon  = $ICT.Antigravity; exeIcon = $EXE.Antigravity; accent = '#818CF8'; bg = '#121320'; badge = 'CLI'; type = 'app'; exe = $EXE.WT; args = "-d `"$HomeDir`" pwsh -NoExit -Command agy"; workDir = $HomeDir }
            @{ name = 'OpenCode';     label = ''; fullLogo = $WL.OpenCode; type = 'app'; exe = $EXE.WT; args = "-d `"$HomeDir`" pwsh -NoExit -Command opencode"; workDir = $HomeDir }
            @{ name = 'GitHub';       label = ''; fullLogo = $HP.GitHub;  type = 'url'; url = 'https://github.com' }
            @{ name = 'AgentPad Live'; nativeRef = $AGENTPAD_WORKSPACE }
        )
    },
    @{
        id = '43C35F25A7054DF3BE1FD5AEDFA01A6D'
        name = 'Videojuegos y tal'
        keys = @(
            @{ name = 'Battle.net';   label = ''; ictIcon = $ICT.BattleNet; logoPng = $WL.BattleNet; accent = '#38BDF8'; bg = '#0E1722'; type = 'app'; exe = $EXE.BattleNet;   workDir = (Split-Path -Parent $EXE.BattleNet) }
            @{ name = 'WoW';          label = ''; exeIcon = $EXE.WoW;         accent = '#F59E0B'; bg = '#1A140C'; type = 'app'; exe = $EXE.WoW;         workDir = (Split-Path -Parent $EXE.WoW) }
            @{ name = 'Overwatch';    label = ''; exeIcon = $EXE.Overwatch;   accent = '#FB923C'; bg = '#1B140E'; type = 'app'; exe = $EXE.Overwatch;   workDir = (Split-Path -Parent $EXE.Overwatch) }
            @{ name = 'Hearthstone';  label = ''; exeIcon = $EXE.Hearthstone; accent = '#FBBF24'; bg = '#1B150D'; type = 'app'; exe = $EXE.Hearthstone; workDir = (Split-Path -Parent $EXE.Hearthstone) }
            @{ name = 'CurseForge';   label = ''; exeIcon = $EXE.CurseForge;  accent = '#F97316'; bg = '#19120D'; type = 'app'; exe = $EXE.CurseForge;  workDir = (Split-Path -Parent $EXE.CurseForge) }
            @{ name = 'Spotify';      label = ''; logoPng = $WL.Spotify;      accent = '#22C55E'; bg = '#0E1A12'; type = 'app'; exe = 'shell:AppsFolder\SpotifyAB.SpotifyMusic_zpdnekdrzrea0!Spotify' }
            @{ name = 'Discord';      label = ''; logoPng = $WL.Discord;      accent = '#5865F2'; bg = '#121426'; type = 'app'; exe = $EXE.Discord; args = '--processStart Discord.exe'; workDir = (Split-Path -Parent $EXE.Discord) }
            @{ name = 'NVIDIA App';   label = ''; logoPng = $WL.Nvidia;       accent = '#4ADE80'; bg = '#0E1A12'; type = 'app'; exe = $EXE.Nvidia;      workDir = (Split-Path -Parent $EXE.Nvidia) }
            @{ name = 'YouTube';      label = ''; logoPng = $WL.YouTube;      accent = '#EF4444'; bg = '#1B1012'; type = 'url'; url = 'https://www.youtube.com' }
        )
    },
    @{
        id = (New-DeterministicGuid 'default-page-monitor-live')
        name = 'Monitor Live'
        keys = @(
            @{ name = 'Agent 1'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___1' }
            @{ name = 'Agent 2'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___2' }
            @{ name = 'Agent 3'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___3' }
            @{ name = 'Agent 4'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___4' }
            @{ name = 'Agent 5'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___5' }
            @{ name = 'Agent 6'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___6' }
            @{ name = 'Agent 7'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___7' }
            @{ name = 'Agent 8'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___8' }
            @{ name = 'Agent 9'; nativeRef = '$AgentPad___Loupedeck.AgentPadPlugin.AgentSlotCommand___9' }
        )
    }
)

$defMacros = New-Object System.Collections.ArrayList
$defPressPages = New-Object System.Collections.ArrayList
$pIdx = 0
foreach ($pg in $DefPageSpecs) {
    $controls = New-Object System.Collections.ArrayList
    for ($c = 0; $c -lt 9; $c++) {
        $kDef = $pg.keys[$c]
        if ($kDef.nativeRef) {
            [void]$controls.Add([ordered]@{
                '$type' = 'Loupedeck.Service.Devices.Loupedeck7Devices.ProfileLayoutControl7, LoupedeckService'
                controlId = $c
                pressAction = $kDef.nativeRef
                rotateAction = $null
            })
        } else {
            $spec = New-MacroSpec "default-v3-p$pIdx-k$c-$($kDef.name)" $kDef
            [void]$defMacros.Add($spec.Macro)
            Write-ActionIconFiles $defProfDir $spec.MacroId $spec.PngBytes
            [void]$controls.Add([ordered]@{
                '$type' = 'Loupedeck.Service.Devices.Loupedeck7Devices.ProfileLayoutControl7, LoupedeckService'
                controlId = $c
                pressAction = $spec.ActionRef
                rotateAction = $null
            })
        }
    }
    [void]$defPressPages.Add([ordered]@{
        '$type' = 'Loupedeck.Service.Devices.Loupedeck7Devices.ProfileLayoutPage7, LoupedeckService'
        name = $pg.id
        displayName = $pg.name
        description = $null
        controls = @($controls)
    })
    $pIdx++
}

$nowUtc = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffffffZ')
$defProfile = [ordered]@{
    '$type' = 'Loupedeck.Service.ApplicationProfile, LoupedeckService'
    name = $defProfileId
    profileFlags = 'None'
    displayName = 'Default General Profile'
    description = ''
    deviceType = 'Loupedeck70'
    applicationName = '@_defaultwin'
    nativePluginName = 'DefaultWin'
    hasNativePlugin = $true
    additionalNativePluginNames = @('AgentPad', 'Cursor', 'AiAssistant', 'Twitch', 'PhilipsHue', 'ObsStudio', 'Streamlabs', 'SkippyPoc')
    lastModifiedTimeUtc = $nowUtc
    profileSettings = [ordered]@{
        '$type' = 'Loupedeck.DictionaryNoCase`1[[System.String, System.Private.CoreLib]], PluginApi'
    }
    actionImages90 = $null
    actionImages60 = $null
    wheelImages = $null
    actionColors = $null
    layout = [ordered]@{
        '$type' = 'Loupedeck.Service.Devices.Loupedeck7Devices.ProfileLayout7, LoupedeckService'
        deviceType = 'Loupedeck70'
        profileFlags = 'None'
        layoutModes = @(
            [ordered]@{
                '$type' = 'Loupedeck.Service.Devices.Loupedeck7Devices.ProfileLayoutMode7, LoupedeckService'
                deviceType = 'Loupedeck70'
                modeName = 'System'
                parentModeName = $null
                actions = $null
                dynamicButtonPages = $null
                dynamicEncoderPages = $null
                workspaces = @(
                    [ordered]@{
                        '$type' = 'Loupedeck.Service.Devices.Loupedeck7Devices.ProfileLayoutWorkspace7, LoupedeckService'
                        name = '18EC41675EFF4E75BA7CBD7F1113F81D'
                        displayName = 'Workspace 1'
                        description = $null
                        pressPages = @($defPressPages)
                        rotatePages = @()
                    }
                )
                homeWorkspaceName = '18EC41675EFF4E75BA7CBD7F1113F81D'
            }
        )
        folderPages = @()
    }
    macroCommands = @($defMacros)
    macroAdjustments = @()
    profileCommands = @()
    profileAdjustments = @()
    conversionHistory = $null
    packageName = 'B3110241A6FA4DAFA8C5E64B55226EC8'
    packageVersion = '1.0.9748.24418'
    profileActions = @()
}

Write-Utf8 (Join-Path $defProfDir 'ProfileInfo.json') ($defProfile | ConvertTo-Json -Depth 20)
Write-Utf8 (Join-Path $defProfDir 'metadata\LoupedeckPackage.yaml') "type: Profile5`r`nname: B3110241A6FA4DAFA8C5E64B55226EC8`r`ndisplayName: Default General Profile`r`nversion: 1.0.9748.24418`r`n"
Write-Utf8 (Join-Path $defProfDir 'metadata\AdvancedInfo.json') "{`r`n    `"additionalPluginNames`": []`r`n}"

$defLp5 = Join-Path $Lp5StageDir 'Default-General-Agents-Gaming-Live-Keypad.lp5'
if (Test-Path $defLp5) { Remove-Item -Force $defLp5 }
[System.IO.Compression.ZipFile]::CreateFromDirectory($defProfDir, $defLp5)
Write-Host "Built Default General Profile (4 pages: General / Agentes / Videojuegos y tal / Monitor Live) -> $defLp5"
