# Nainštaluje práve zostavený inštalátor, spustí appku, odfotí ju a odinštaluje.
$ErrorActionPreference = 'Stop'
$setup = Get-Item build\installer\*-setup.exe
$install = Start-Process $setup.FullName '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -PassThru
if (-not $install.WaitForExit(120000)) { throw 'Inštalátor neskončil' }
$app = "$env:LOCALAPPDATA\Programs\Redmine Tracker"

# Prvé spustenie nechá okno viditeľné.
$p = Start-Process "$app\redmine_tracker.exe" -PassThru
Start-Sleep 12
if ($p.HasExited) { throw "Appka hneď skončila, kód $($p.ExitCode)" }
$p.Refresh()
if ($p.MainWindowTitle -ne 'Redmine Tracker') { throw "Okno sa neukázalo: '$($p.MainWindowTitle)'" }

# Druhé spustenie sa má samo ukončiť.
$second = Start-Process "$app\redmine_tracker.exe" -PassThru
if (-not $second.WaitForExit(15000)) { throw 'Appka beží dvakrát' }

Add-Type -AssemblyName System.Drawing, System.Windows.Forms
$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$image = New-Object System.Drawing.Bitmap $b.Width, $b.Height
[System.Drawing.Graphics]::FromImage($image).CopyFromScreen(0, 0, 0, 0, $image.Size)
$image.Save("$pwd\build\screenshot.png")

# Spustenie po štarte Windows nechá okno skryté.
Stop-Process $p -Force
Start-Sleep 2
$p = Start-Process "$app\redmine_tracker.exe" '--hidden' -PassThru
Start-Sleep 8
if ($p.HasExited) { throw "Skrytá appka skončila, kód $($p.ExitCode)" }
$p.Refresh()
if ($p.MainWindowHandle -ne 0) { throw 'Okno sa pri skrytom spustení ukázalo' }

Start-Process "$app\unins000.exe" '/VERYSILENT /SUPPRESSMSGBOXES' -Wait
Start-Sleep 3
if (Test-Path "$app\redmine_tracker.exe") { throw 'Odinštalovanie nechalo appku na disku' }
Write-Host 'Inštalátor, spustenie, druhá inštancia, skrytý štart a odinštalovanie sú v poriadku.'
