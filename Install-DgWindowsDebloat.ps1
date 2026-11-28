#Requires -Version 5.1
<#
.SYNOPSIS
    GUI installer for Dg-Windows10debloatgui.ps1.
.DESCRIPTION
    Installs the debloat GUI per-user and optionally creates Desktop and Start Menu shortcuts.
#>

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# Hide the installer console when launched from a terminal or script host.
try {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class DgDebloatInstallerConsole {
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}
'@ -ErrorAction SilentlyContinue
    $consoleHandle = [DgDebloatInstallerConsole]::GetConsoleWindow()
    if ($consoleHandle -ne [IntPtr]::Zero) { [void][DgDebloatInstallerConsole]::ShowWindow($consoleHandle, 0) }
} catch { }

$sourceScript = Join-Path $PSScriptRoot 'Dg-Windows10debloatgui.ps1'
if (-not (Test-Path -LiteralPath $sourceScript -PathType Leaf)) {
    [System.Windows.Forms.MessageBox]::Show("The debloat app was not found beside this installer:`r`n$sourceScript", 'Debloat Installer', 'OK', 'Error') | Out-Null
    exit 1
}

function New-DebloatIcon {
    param([Parameter(Mandatory)][string]$Path)
    $size = 256
    $bitmap = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $graphics.Clear([System.Drawing.Color]::Transparent)
    $rect = New-Object System.Drawing.Rectangle(12, 12, 232, 232)
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, [System.Drawing.Color]::FromArgb(255, 18, 34, 63), [System.Drawing.Color]::FromArgb(255, 8, 12, 24), 45)
    $pathShape = New-Object System.Drawing.Drawing2D.GraphicsPath
    $radius = 44
    $pathShape.AddArc(12, 12, $radius, $radius, 180, 90)
    $pathShape.AddArc(244-$radius, 12, $radius, $radius, 270, 90)
    $pathShape.AddArc(244-$radius, 244-$radius, $radius, $radius, 0, 90)
    $pathShape.AddArc(12, 244-$radius, $radius, $radius, 90, 90)
    $pathShape.CloseFigure()
    $graphics.FillPath($bgBrush, $pathShape)
    $outline = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 59, 130, 246), 8)
    $graphics.DrawPath($outline, $pathShape)

    # Shield mark
    $shield = New-Object System.Drawing.Drawing2D.GraphicsPath
    $shield.AddPolygon([System.Drawing.Point[]]@(
        (New-Object System.Drawing.Point(128, 42)),
        (New-Object System.Drawing.Point(190, 66)),
        (New-Object System.Drawing.Point(184, 139)),
        (New-Object System.Drawing.Point(160, 179)),
        (New-Object System.Drawing.Point(128, 204)),
        (New-Object System.Drawing.Point(96, 179)),
        (New-Object System.Drawing.Point(72, 139)),
        (New-Object System.Drawing.Point(66, 66))))
    $shieldBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 24, 50, 87))
    $graphics.FillPath($shieldBrush, $shield)
    $shieldPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 96, 165, 250), 7)
    $graphics.DrawPath($shieldPen, $shield)

    # Check mark
    $checkPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 52, 211, 153), 17)
    $checkPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $checkPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $checkPen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $graphics.DrawLines($checkPen, [System.Drawing.Point[]]@(
        (New-Object System.Drawing.Point(96, 120)),
        (New-Object System.Drawing.Point(119, 144)),
        (New-Object System.Drawing.Point(164, 96))))

    $pngStream = New-Object System.IO.MemoryStream
    $bitmap.Save($pngStream, [System.Drawing.Imaging.ImageFormat]::Png)
    $pngBytes = $pngStream.ToArray()
    $icoStream = [System.IO.File]::Create($Path)
    try {
        $writer = New-Object System.IO.BinaryWriter($icoStream)
        $writer.Write([UInt16]0); $writer.Write([UInt16]1); $writer.Write([UInt16]1)
        $writer.Write([byte]0); $writer.Write([byte]0); $writer.Write([byte]0); $writer.Write([byte]0)
        $writer.Write([UInt16]1); $writer.Write([UInt16]32)
        $writer.Write([UInt32]$pngBytes.Length); $writer.Write([UInt32]22)
        $writer.Write($pngBytes); $writer.Flush(); $writer.Dispose()
    } finally { $icoStream.Dispose(); $pngStream.Dispose(); $graphics.Dispose(); $bitmap.Dispose(); $bgBrush.Dispose(); $pathShape.Dispose(); $outline.Dispose(); $shield.Dispose(); $shieldBrush.Dispose(); $shieldPen.Dispose(); $checkPen.Dispose() }
}

function New-AppShortcut {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$TargetScript,
        [Parameter(Mandatory)][string]$IconPath,
        [Parameter(Mandatory)][string]$WorkingDirectory
    )
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut($Path)
    $shortcut.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $shortcut.Arguments = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $TargetScript + '"'
    $shortcut.WorkingDirectory = $WorkingDirectory
    $shortcut.Description = 'Windows Debloat Utility'
    $shortcut.IconLocation = $IconPath + ',0'
    $shortcut.Save()
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Windows Debloat Utility - Installer'
$form.Size = New-Object System.Drawing.Size(570, 410)
$form.MinimumSize = New-Object System.Drawing.Size(570, 410)
$form.MaximumSize = New-Object System.Drawing.Size(570, 410)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.MinimizeBox = $false
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)
$form.BackColor = [System.Drawing.Color]::FromArgb(248, 250, 253)

$banner = New-Object System.Windows.Forms.Panel
$banner.Location = New-Object System.Drawing.Point(0, 0)
$banner.Size = New-Object System.Drawing.Size(570, 82)
$banner.BackColor = [System.Drawing.Color]::FromArgb(19, 38, 67)
$form.Controls.Add($banner)
$title = New-Object System.Windows.Forms.Label
$title.Text = 'Windows Debloat Utility  v1.2.0'
$title.Location = New-Object System.Drawing.Point(22, 15)
$title.Size = New-Object System.Drawing.Size(520, 30)
$title.ForeColor = [System.Drawing.Color]::White
$title.Font = New-Object System.Drawing.Font('Segoe UI Semibold', 16)
$banner.Controls.Add($title)
$subtitle = New-Object System.Windows.Forms.Label
$subtitle.Text = 'Choose where to install and which shortcuts to create.'
$subtitle.Location = New-Object System.Drawing.Point(24, 49)
$subtitle.Size = New-Object System.Drawing.Size(500, 20)
$subtitle.ForeColor = [System.Drawing.Color]::FromArgb(193, 209, 230)
$banner.Controls.Add($subtitle)

$pathLabel = New-Object System.Windows.Forms.Label
$pathLabel.Text = 'Install location'
$pathLabel.Location = New-Object System.Drawing.Point(24, 105)
$pathLabel.Size = New-Object System.Drawing.Size(500, 22)
$pathLabel.Font = New-Object System.Drawing.Font('Segoe UI Semibold', 9)
$form.Controls.Add($pathLabel)
$pathBox = New-Object System.Windows.Forms.TextBox
$pathBox.Location = New-Object System.Drawing.Point(24, 130)
$pathBox.Size = New-Object System.Drawing.Size(415, 25)
$pathBox.Text = Join-Path $env:LOCALAPPDATA 'Programs\DgWindowsDebloat'
$form.Controls.Add($pathBox)
$browse = New-Object System.Windows.Forms.Button
$browse.Text = 'Browse...'
$browse.Location = New-Object System.Drawing.Point(448, 128)
$browse.Size = New-Object System.Drawing.Size(96, 28)
$form.Controls.Add($browse)
$browse.Add_Click({
    $picker = New-Object System.Windows.Forms.FolderBrowserDialog
    $picker.Description = 'Choose the installation folder'
    $picker.SelectedPath = $pathBox.Text
    $picker.ShowNewFolderButton = $true
    if ($picker.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK) { $pathBox.Text = $picker.SelectedPath }
    $picker.Dispose()
})

$shortcutGroup = New-Object System.Windows.Forms.GroupBox
$shortcutGroup.Text = 'Shortcuts and launch'
$shortcutGroup.Location = New-Object System.Drawing.Point(24, 176)
$shortcutGroup.Size = New-Object System.Drawing.Size(520, 126)
$form.Controls.Add($shortcutGroup)
$desktopCheck = New-Object System.Windows.Forms.CheckBox
$desktopCheck.Text = 'Create Desktop shortcut with custom app icon'
$desktopCheck.Location = New-Object System.Drawing.Point(18, 28)
$desktopCheck.Size = New-Object System.Drawing.Size(480, 24)
$desktopCheck.Checked = $true
$shortcutGroup.Controls.Add($desktopCheck)
$startMenuCheck = New-Object System.Windows.Forms.CheckBox
$startMenuCheck.Text = 'Create Start Menu shortcut'
$startMenuCheck.Location = New-Object System.Drawing.Point(18, 57)
$startMenuCheck.Size = New-Object System.Drawing.Size(480, 24)
$startMenuCheck.Checked = $true
$shortcutGroup.Controls.Add($startMenuCheck)
$launchCheck = New-Object System.Windows.Forms.CheckBox
$launchCheck.Text = 'Launch the app when installation finishes'
$launchCheck.Location = New-Object System.Drawing.Point(18, 86)
$launchCheck.Size = New-Object System.Drawing.Size(480, 24)
$launchCheck.Checked = $false
$shortcutGroup.Controls.Add($launchCheck)

$note = New-Object System.Windows.Forms.Label
$note.Text = 'Per-user install; administrator approval is requested only when the debloat app is launched.'
$note.Location = New-Object System.Drawing.Point(25, 315)
$note.Size = New-Object System.Drawing.Size(515, 24)
$note.ForeColor = [System.Drawing.Color]::FromArgb(85, 99, 115)
$form.Controls.Add($note)
$install = New-Object System.Windows.Forms.Button
$install.Text = 'Install'
$install.Location = New-Object System.Drawing.Point(350, 345)
$install.Size = New-Object System.Drawing.Size(92, 32)
$install.BackColor = [System.Drawing.Color]::FromArgb(37, 99, 235)
$install.ForeColor = [System.Drawing.Color]::White
$install.FlatStyle = 'Flat'
$install.FlatAppearance.BorderSize = 0
$form.Controls.Add($install)
$cancel = New-Object System.Windows.Forms.Button
$cancel.Text = 'Cancel'
$cancel.Location = New-Object System.Drawing.Point(452, 345)
$cancel.Size = New-Object System.Drawing.Size(92, 32)
$cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
$form.Controls.Add($cancel)
$form.CancelButton = $cancel

$install.Add_Click({
    $installPath = [Environment]::ExpandEnvironmentVariables($pathBox.Text.Trim())
    if ([string]::IsNullOrWhiteSpace($installPath)) {
        [System.Windows.Forms.MessageBox]::Show('Choose an installation folder first.', 'Installer', 'OK', 'Warning') | Out-Null
        return
    }
    $install.Enabled = $false
    try {
        if (-not (Test-Path -LiteralPath $installPath)) { New-Item -ItemType Directory -Path $installPath -Force | Out-Null }
        $installedScript = Join-Path $installPath 'Dg-Windows10debloatgui.ps1'
        $installedIcon = Join-Path $installPath 'Dg-WindowsDebloat.ico'
        Copy-Item -LiteralPath $sourceScript -Destination $installedScript -Force
        New-DebloatIcon -Path $installedIcon

        $created = [System.Collections.Generic.List[string]]::new()
        if ($desktopCheck.Checked) {
            $desktopPath = [Environment]::GetFolderPath([Environment+SpecialFolder]::DesktopDirectory)
            $desktopShortcut = Join-Path $desktopPath 'Windows Debloat Utility.lnk'
            New-AppShortcut -Path $desktopShortcut -TargetScript $installedScript -IconPath $installedIcon -WorkingDirectory $installPath
            $created.Add($desktopShortcut)
        }
        if ($startMenuCheck.Checked) {
            $menuFolder = Join-Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::Programs)) 'Windows Debloat Utility'
            if (-not (Test-Path -LiteralPath $menuFolder)) { New-Item -ItemType Directory -Path $menuFolder -Force | Out-Null }
            $menuShortcut = Join-Path $menuFolder 'Windows Debloat Utility.lnk'
            New-AppShortcut -Path $menuShortcut -TargetScript $installedScript -IconPath $installedIcon -WorkingDirectory $installPath
            $created.Add($menuShortcut)
        }

        $message = "Installed to:`r`n$installPath`r`n`r`nShortcuts created: $($created.Count)"
        [System.Windows.Forms.MessageBox]::Show($message, 'Installation complete', 'OK', 'Information') | Out-Null
        $form.Tag = [pscustomobject]@{ Script=$installedScript; Launch=[bool]$launchCheck.Checked }
        $form.DialogResult = [System.Windows.Forms.DialogResult]::OK
        $form.Close()
    } catch {
        $install.Enabled = $true
        [System.Windows.Forms.MessageBox]::Show("Installation failed:`r`n$($_.Exception.Message)", 'Installer error', 'OK', 'Error') | Out-Null
    }
})

$result = $form.ShowDialog()
if ($result -eq [System.Windows.Forms.DialogResult]::OK -and $form.Tag -and $form.Tag.Launch) {
    Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $form.Tag.Script + '"')
}
$form.Dispose()
