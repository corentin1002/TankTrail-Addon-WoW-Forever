param(
  [string]$Out       = "$PSScriptRoot\curseforge-avatar.png",
  # face du bouclier : clair (haut gauche) -> foncé (bas droite)
  [string]$FaceLight = '#3F78CF',
  [string]$FaceDark  = '#16336A',
  # fond : couleur des bords et lueur au centre
  [string]$BgDark    = '#1A0A0E',
  [string]$BgGlow    = '#6B2430'
)
# Avatar CurseForge de TankTrail : un grand bouclier de tank à la face unie, avec un viseur doré
# par-dessus. Dessiné de zéro avec des formes vectorielles (aucune image du jeu), 400 x 400 px.
Add-Type -AssemblyName System.Drawing
$S = 400
$bmp = New-Object System.Drawing.Bitmap $S, $S
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'

function C($hex, $a = 255) { $c = [System.Drawing.ColorTranslator]::FromHtml($hex); [System.Drawing.Color]::FromArgb($a, $c) }
function PF($x, $y) { New-Object System.Drawing.PointF $x, $y }

# --- Fond : coins arrondis, dégradé radial ($BgGlow au centre vers $BgDark) ---
$g.Clear([System.Drawing.Color]::Transparent)
$bg = New-Object System.Drawing.Drawing2D.GraphicsPath
$r = 70
$bg.AddArc(0, 0, $r, $r, 180, 90); $bg.AddArc($S - $r, 0, $r, $r, 270, 90)
$bg.AddArc($S - $r, $S - $r, $r, $r, 0, 90); $bg.AddArc(0, $S - $r, $r, $r, 90, 90); $bg.CloseFigure()
$g.FillPath((New-Object System.Drawing.SolidBrush (C $BgDark)), $bg)
$glowPath = New-Object System.Drawing.Drawing2D.GraphicsPath
$glowPath.AddEllipse(-60, -60, 520, 520)
$glow = New-Object System.Drawing.Drawing2D.PathGradientBrush $glowPath
$glow.CenterPoint = PF 200 185
$glow.CenterColor = C $BgGlow
$glow.SurroundColors = @((C $BgDark))
$g.SetClip($bg)
$g.FillPath($glow, $glowPath)

# Rayons discrets derrière le bouclier
$rayBrush = New-Object System.Drawing.SolidBrush (C '#FFFFFF' 14)
for ($a = 0; $a -lt 360; $a += 30) {
  $state = $g.Save()
  $g.TranslateTransform(200, 195)
  $g.RotateTransform($a)
  $ray = New-Object System.Drawing.Drawing2D.GraphicsPath
  $ray.AddPolygon(@((PF 0 0), (PF 300 -28), (PF 300 28)))
  $g.FillPath($rayBrush, $ray)
  $g.Restore($state)
}

# --- Bouclier (forme d'écu) ---
function ShieldPath($l, $t, $w, $h) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $rr = $l + $w; $mid = $l + $w / 2; $bottom = $t + $h
  # bord haut légèrement creusé au centre
  $p.AddBezier((PF $l $t), (PF ($l + $w * 0.3) ($t + 8)), (PF ($mid - 20) ($t + 14)), (PF $mid ($t + 16)))
  $p.AddBezier((PF $mid ($t + 16)), (PF ($mid + 20) ($t + 14)), (PF ($rr - $w * 0.3) ($t + 8)), (PF $rr $t))
  $p.AddLine((PF $rr $t), (PF $rr ($t + $h * 0.42)))
  $p.AddBezier((PF $rr ($t + $h * 0.42)), (PF $rr ($t + $h * 0.74)), (PF ($mid + 50) ($bottom - 22)), (PF $mid $bottom))
  $p.AddBezier((PF $mid $bottom), (PF ($mid - 50) ($bottom - 22)), (PF $l ($t + $h * 0.74)), (PF $l ($t + $h * 0.42)))
  $p.CloseFigure()
  $p
}
$sl = 92; $st = 58; $sw = 216; $sh = 292
$outer = ShieldPath $sl $st $sw $sh
$inner = ShieldPath ($sl + 16) ($st + 16) ($sw - 32) ($sh - 34)

# Ombre portée
$state = $g.Save()
$g.TranslateTransform(8, 10)
$g.FillPath((New-Object System.Drawing.SolidBrush (C '#000000' 110)), $outer)
$g.Restore($state)

# Bordure en acier
$steel = New-Object System.Drawing.Drawing2D.LinearGradientBrush ((PF $sl $st), (PF ($sl + $sw) ($st + $sh)), (C '#E4EAF2'), (C '#5B6779'))
$g.FillPath($steel, $outer)

# Face : couleur unie (léger dégradé pour le volume), découpée à la forme du bouclier
$cx = 200; $cy = 190
$g.SetClip($inner, 'Intersect')
$face = New-Object System.Drawing.Drawing2D.LinearGradientBrush ((PF $sl $st), (PF ($sl + $sw) ($st + $sh)), (C $FaceLight), (C $FaceDark))
$g.FillPath($face, $inner)
# Reflet en haut à gauche
# (le dégradé couvre tout le bouclier : sinon il se répète et laisse une bande claire en bas à droite)
$shine = New-Object System.Drawing.Drawing2D.LinearGradientBrush ((PF ($sl - 2) ($st - 2)), (PF ($sl + $sw + 2) ($st + $sh + 2)), (C '#FFFFFF' 70), (C '#FFFFFF' 0))
$g.FillPath($shine, $inner)
$g.ResetClip()
$g.SetClip($bg)

# Contours du bouclier
$pen = New-Object System.Drawing.Pen (C '#141A26'), 6
$pen.LineJoin = 'Round'
$g.DrawPath($pen, $outer)
$pen2 = New-Object System.Drawing.Pen (C '#141A26' 220), 4
$pen2.LineJoin = 'Round'
$g.DrawPath($pen2, $inner)

# Rivets sur la bordure
$rivet = New-Object System.Drawing.SolidBrush (C '#2A3140')
foreach ($p in @(@(104, 72), @(296, 72), @(103, 170), @(297, 170), @(136, 290), @(264, 290))) {
  $g.FillEllipse($rivet, $p[0] - 5, $p[1] - 5, 10, 10)
  $g.FillEllipse((New-Object System.Drawing.SolidBrush (C '#FFFFFF' 120)), $p[0] - 3, $p[1] - 4, 4, 4)
}

# --- Viseur doré par-dessus ---
$gold = C '#F5C542'
$outline = New-Object System.Drawing.Pen (C '#141A26'), 12
$outline.StartCap = 'Round'; $outline.EndCap = 'Round'
$cross = New-Object System.Drawing.Pen $gold, 7
$cross.StartCap = 'Round'; $cross.EndCap = 'Round'
$segs = @(@($cx, ($cy - 150), $cx, ($cy - 42)), @($cx, ($cy + 42), $cx, ($cy + 135)),
          @(($cx - 165), $cy, ($cx - 42), $cy), @(($cx + 42), $cy, ($cx + 165), $cy))
foreach ($s in $segs) { $g.DrawLine($outline, $s[0], $s[1], $s[2], $s[3]) }
$g.DrawEllipse($outline, $cx - 60, $cy - 60, 120, 120)
foreach ($s in $segs) { $g.DrawLine($cross, $s[0], $s[1], $s[2], $s[3]) }
$g.DrawEllipse((New-Object System.Drawing.Pen $gold, 6), $cx - 60, $cy - 60, 120, 120)
# point central
$g.FillEllipse((New-Object System.Drawing.SolidBrush (C '#141A26')), $cx - 9, $cy - 9, 18, 18)
$g.FillEllipse((New-Object System.Drawing.SolidBrush $gold), $cx - 6, $cy - 6, 12, 12)

# Cadre doré
$g.ResetClip()
$g.DrawPath((New-Object System.Drawing.Pen (C '#E0B243' 220), 6), $bg)

$bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
"ok : $Out"
