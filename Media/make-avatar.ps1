param([string]$Out = "$PSScriptRoot\curseforge-avatar.png")
# Avatar CurseForge de TankTrail : un bouclier de tank marqué d'une cible, suivi d'une traînée de pas.
# Dessiné de zéro avec des formes vectorielles (aucune image du jeu), 400 x 400 px.
Add-Type -AssemblyName System.Drawing
$S = 400
$bmp = New-Object System.Drawing.Bitmap $S, $S
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'

function C($hex, $a = 255) { $c = [System.Drawing.ColorTranslator]::FromHtml($hex); [System.Drawing.Color]::FromArgb($a, $c) }
function PF($x, $y) { New-Object System.Drawing.PointF $x, $y }

# --- Fond : coins arrondis, dégradé radial rouge sombre ---
$g.Clear([System.Drawing.Color]::Transparent)
$bg = New-Object System.Drawing.Drawing2D.GraphicsPath
$r = 64
$bg.AddArc(0, 0, $r, $r, 180, 90); $bg.AddArc($S - $r, 0, $r, $r, 270, 90)
$bg.AddArc($S - $r, $S - $r, $r, $r, 0, 90); $bg.AddArc(0, $S - $r, $r, $r, 90, 90); $bg.CloseFigure()
$g.FillPath((New-Object System.Drawing.SolidBrush (C '#1A0D10')), $bg)
$glowPath = New-Object System.Drawing.Drawing2D.GraphicsPath
$glowPath.AddEllipse(-40, -40, 480, 480)
$glow = New-Object System.Drawing.Drawing2D.PathGradientBrush $glowPath
$glow.CenterPoint = PF 215 175
$glow.CenterColor = C '#6B2430'
$glow.SurroundColors = @((C '#1A0D10'))
$g.SetClip($bg)
$g.FillPath($glow, $glowPath)

# --- Traînée de pas (de bas à gauche vers le bouclier) ---
$step = New-Object System.Drawing.SolidBrush (C '#F2C14E' 0)
$steps = @(@(52, 338, 70), @(84, 318, 95), @(108, 296, 125), @(140, 282, 155), @(160, 258, 190))
$i = 0
foreach ($s in $steps) {
  $alpha = $s[2]
  $b = New-Object System.Drawing.SolidBrush (C '#F2C14E' $alpha)
  $state = $g.Save()
  $g.TranslateTransform($s[0], $s[1])
  $g.RotateTransform(-35)
  $dx = if ($i % 2 -eq 0) { -7 } else { 7 }
  $g.FillEllipse($b, $dx - 6, -10, 12, 18)      # semelle
  $g.FillEllipse($b, $dx - 5, -18, 10, 7)       # orteils
  $g.Restore($state)
  $i++
}

# --- Ombre du bouclier ---
$sh = New-Object System.Drawing.Drawing2D.GraphicsPath
$sh.AddEllipse(150, 318, 170, 30)
$shb = New-Object System.Drawing.Drawing2D.PathGradientBrush $sh
$shb.CenterColor = C '#000000' 150
$shb.SurroundColors = @((C '#000000' 0))
$g.FillPath($shb, $sh)

# --- Bouclier ---
function ShieldPath($l, $t, $w, $h) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $rr = $l + $w; $mid = $l + $w / 2; $bottom = $t + $h
  $p.AddLine((PF ($l + 14) $t), (PF ($rr - 14) $t))
  $p.AddBezier((PF ($rr - 14) $t), (PF ($rr - 2) ($t + 2)), (PF $rr ($t + 10)), (PF $rr ($t + 22)))
  $p.AddLine((PF $rr ($t + 22)), (PF $rr ($t + $h * 0.45)))
  $p.AddBezier((PF $rr ($t + $h * 0.45)), (PF $rr ($t + $h * 0.75)), (PF ($mid + 40) ($bottom - 18)), (PF $mid $bottom))
  $p.AddBezier((PF $mid $bottom), (PF ($mid - 40) ($bottom - 18)), (PF $l ($t + $h * 0.75)), (PF $l ($t + $h * 0.45)))
  $p.AddLine((PF $l ($t + $h * 0.45)), (PF $l ($t + 22)))
  $p.AddBezier((PF $l ($t + 22)), (PF $l ($t + 10)), (PF ($l + 2) ($t + 2)), (PF ($l + 14) $t))
  $p.CloseFigure()
  $p
}
$outer = ShieldPath 145 70 170 250
$inner = ShieldPath 160 84 140 220

$steel = New-Object System.Drawing.Drawing2D.LinearGradientBrush ((PF 145 70), (PF 315 320), (C '#C9D3E0'), (C '#5D6B80'))
$g.FillPath($steel, $outer)
$face = New-Object System.Drawing.Drawing2D.LinearGradientBrush ((PF 160 84), (PF 300 304), (C '#2F5DA8'), (C '#16305E'))
$g.FillPath($face, $inner)

# Reflet sur la moitié gauche
$g.SetClip($inner, 'Intersect')
$g.FillRectangle((New-Object System.Drawing.SolidBrush (C '#FFFFFF' 28)), 160, 84, 70, 230)
$g.ResetClip()
$g.SetClip($bg)

# --- Cible au centre du bouclier ---
$cx = 230; $cy = 185
$ring = New-Object System.Drawing.Pen (C '#F2C14E'), 7
$g.DrawEllipse($ring, $cx - 48, $cy - 48, 96, 96)
$ring2 = New-Object System.Drawing.Pen (C '#F2C14E'), 6
$g.DrawEllipse($ring2, $cx - 25, $cy - 25, 50, 50)
$g.FillEllipse((New-Object System.Drawing.SolidBrush (C '#E8463C')), $cx - 11, $cy - 11, 22, 22)
$cross = New-Object System.Drawing.Pen (C '#F2C14E'), 5
$cross.StartCap = 'Round'; $cross.EndCap = 'Round'
$g.DrawLine($cross, $cx, $cy - 66, $cx, $cy - 54)
$g.DrawLine($cross, $cx, $cy + 54, $cx, $cy + 66)
$g.DrawLine($cross, $cx - 66, $cy, $cx - 54, $cy)
$g.DrawLine($cross, $cx + 54, $cy, $cx + 66, $cy)

# Contours du bouclier
$pen = New-Object System.Drawing.Pen (C '#1B1F2A'), 6
$pen.LineJoin = 'Round'
$g.DrawPath($pen, $outer)
$pen2 = New-Object System.Drawing.Pen (C '#1B1F2A' 200), 3
$g.DrawPath($pen2, $inner)

# Cadre doré discret
$g.ResetClip()
$g.DrawPath((New-Object System.Drawing.Pen (C '#E8B64A' 200), 5), $bg)

$bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
"ok : $Out"
