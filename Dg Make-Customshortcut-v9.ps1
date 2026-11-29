##[Ps1 To Exe]
##
##Kd3HDZOFADWE8uO1
##Nc3NCtDXTlGDjpvY4jNy9nfnQWcXSsLWirOz0ZG58fyisibWKQ==
##Kd3HFJGZHWLWoLaVvnQnhQ==
##LM/RF4eFHHGZ7/K1
##K8rLFtDXTie5
##OsHQCZGeTiiZ4tI=
##OcrLFtDXTiW5
##LM/BD5WYTiiZ4tI=
##McvWDJ+OTiiZ4tI=
##OMvOC56PFnzN8u+Vs1Q=
##M9jHFoeYB2Hc8u+Vs1Q=
##PdrWFpmIG2HcofKIo2QX
##OMfRFJyLFzWE8uK1
##KsfMAp/KUzWJ0g==
##OsfOAYaPHGbQvbyVvnQX
##LNzNAIWJGmPcoKHc7Do3uAuO
##LNzNAIWJGnvYv7eVvnQX
##M9zLA5mED3nfu77Q7TV64AuzAgg=
##NcDWAYKED3nfu77Q7TV64AuzAgg=
##OMvRB4KDHmHQvbyVvnQX
##P8HPFJGEFzWE8tI=
##KNzDAJWHD2fS8u+Vgw==
##P8HSHYKDCX3N8u+Vgw==
##LNzLEpGeC3fMu77Ro2k3hQ==
##L97HB5mLAnfMu77Ro2k3hQ==
##P8HPCZWEGmaZ7/K1
##L8/UAdDXTlaDjofG5iZk2W/Jfkwufc6Ptqab6YC3+qfPrjbNRpcHQVtlgirpEAW4Qfdy
##Kc/BRM3KXhU=
##
##
##fd6a9f26a06ea3bc99616d4851b372ba
#Requires -Version 5.1

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class DgShortcutCreatorConsole {
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}
[ComImport, Guid("00021401-0000-0000-C000-000000000046"), ClassInterface(ClassInterfaceType.None)]
public class DgShortcutShellLink {}
[ComImport, Guid("45E2B4AE-B1C3-11D0-B92F-00A0C90312E1"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IDgShortcutDataList {
    [PreserveSig] int AddDataBlock(IntPtr dataBlock);
    [PreserveSig] int CopyDataBlock(uint signature, out IntPtr dataBlock);
    [PreserveSig] int RemoveDataBlock(uint signature);
    [PreserveSig] int GetFlags(out uint flags);
    [PreserveSig] int SetFlags(uint flags);
}
public static class DgShortcutElevation {
    private const uint RunAsUserFlag = 0x00002000;
    public static void SetRunAsAdmin(string shortcutPath, bool enabled) {
        object link = null;
        try {
            link = new DgShortcutShellLink();
            var persist = (System.Runtime.InteropServices.ComTypes.IPersistFile)link;
            persist.Load(shortcutPath, 0);
            var dataList = (IDgShortcutDataList)link;
            uint flags;
            Marshal.ThrowExceptionForHR(dataList.GetFlags(out flags));
            flags = enabled ? flags | RunAsUserFlag : flags & ~RunAsUserFlag;
            Marshal.ThrowExceptionForHR(dataList.SetFlags(flags));
            persist.Save(shortcutPath, true);
        } finally {
            if (link != null && Marshal.IsComObject(link)) Marshal.FinalReleaseComObject(link);
        }
    }
}
'@

$consoleHandle = [DgShortcutCreatorConsole]::GetConsoleWindow()
if ($consoleHandle -ne [IntPtr]::Zero) {
    [void][DgShortcutCreatorConsole]::ShowWindow($consoleHandle, 0)
}

function New-MyShortcut {
    param(
        [Parameter(Mandatory)][string]$OutputPath,
        [Parameter(Mandatory)][string]$Target,
        [string]$Arguments,
        [Parameter(Mandatory)][string]$WorkingDirectory,
        [string]$Icon,
        [Parameter(Mandatory)][string]$Description,
        [bool]$Elevate
    )

    $shell = $null
    $shortcut = $null
    try {
        $shell = New-Object -ComObject WScript.Shell
        $shortcut = $shell.CreateShortcut($OutputPath)
        $shortcut.TargetPath = $Target
        $shortcut.Arguments = $Arguments
        $shortcut.WorkingDirectory = $WorkingDirectory
        $shortcut.Description = $Description
        if ($Icon) { $shortcut.IconLocation = "$Icon,0" }
        $shortcut.Save()
    } finally {
        if ($shortcut) { [void][System.Runtime.InteropServices.Marshal]::FinalReleaseComObject($shortcut) }
        if ($shell) { [void][System.Runtime.InteropServices.Marshal]::FinalReleaseComObject($shell) }
    }

    if ($Elevate) {
        [DgShortcutElevation]::SetRunAsAdmin($OutputPath, $true)
    }
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Custom Shortcut Creator'
$form.Size = New-Object System.Drawing.Size(670, 620)
$form.MinimumSize = New-Object System.Drawing.Size(650, 590)
$form.StartPosition = 'CenterScreen'
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)
$form.BackColor = [System.Drawing.Color]::FromArgb(245, 248, 252)
$appIconPath = Join-Path $PSScriptRoot 'Dg-WindowsDebloat.ico'
if (Test-Path -LiteralPath $appIconPath -PathType Leaf) {
    $form.Icon = New-Object System.Drawing.Icon($appIconPath)
}

$banner = New-Object System.Windows.Forms.Panel
$banner.Dock = 'Top'
$banner.Height = 82
$banner.BackColor = [System.Drawing.Color]::FromArgb(19, 38, 67)
$form.Controls.Add($banner)

$title = New-Object System.Windows.Forms.Label
$title.Text = 'Create shortcuts'
$title.Location = New-Object System.Drawing.Point(22, 14)
$title.Size = New-Object System.Drawing.Size(600, 32)
$title.ForeColor = [System.Drawing.Color]::White
$title.Font = New-Object System.Drawing.Font('Segoe UI Semibold', 17)
$banner.Controls.Add($title)

$subtitle = New-Object System.Windows.Forms.Label
$subtitle.Text = 'Choose a target, customize the shortcut, and select where it should appear.'
$subtitle.Location = New-Object System.Drawing.Point(24, 49)
$subtitle.Size = New-Object System.Drawing.Size(610, 22)
$subtitle.ForeColor = [System.Drawing.Color]::FromArgb(193, 209, 230)
$banner.Controls.Add($subtitle)

$nameLabel = New-Object System.Windows.Forms.Label
$nameLabel.Text = 'Shortcut name'
$nameLabel.Location = New-Object System.Drawing.Point(24, 101)
$nameLabel.Size = New-Object System.Drawing.Size(170, 20)
$form.Controls.Add($nameLabel)
$nameBox = New-Object System.Windows.Forms.TextBox
$nameBox.Text = 'My Application'
$nameBox.Location = New-Object System.Drawing.Point(24, 123)
$nameBox.Size = New-Object System.Drawing.Size(600, 25)
$nameBox.Anchor = 'Top,Left,Right'
$form.Controls.Add($nameBox)

$targetLabel = New-Object System.Windows.Forms.Label
$targetLabel.Text = 'Target file'
$targetLabel.Location = New-Object System.Drawing.Point(24, 160)
$targetLabel.Size = New-Object System.Drawing.Size(170, 20)
$form.Controls.Add($targetLabel)
$targetBox = New-Object System.Windows.Forms.TextBox
$targetBox.Location = New-Object System.Drawing.Point(24, 182)
$targetBox.Size = New-Object System.Drawing.Size(490, 25)
$targetBox.Anchor = 'Top,Left,Right'
$form.Controls.Add($targetBox)
$targetBrowse = New-Object System.Windows.Forms.Button
$targetBrowse.Text = 'Browse...'
$targetBrowse.Location = New-Object System.Drawing.Point(526, 180)
$targetBrowse.Size = New-Object System.Drawing.Size(98, 28)
$targetBrowse.Anchor = 'Top,Right'
$form.Controls.Add($targetBrowse)

$argumentsLabel = New-Object System.Windows.Forms.Label
$argumentsLabel.Text = 'Arguments (optional)'
$argumentsLabel.Location = New-Object System.Drawing.Point(24, 219)
$argumentsLabel.Size = New-Object System.Drawing.Size(190, 20)
$form.Controls.Add($argumentsLabel)
$argumentsBox = New-Object System.Windows.Forms.TextBox
$argumentsBox.Location = New-Object System.Drawing.Point(24, 241)
$argumentsBox.Size = New-Object System.Drawing.Size(600, 25)
$argumentsBox.Anchor = 'Top,Left,Right'
$form.Controls.Add($argumentsBox)

$workingLabel = New-Object System.Windows.Forms.Label
$workingLabel.Text = 'Start in folder'
$workingLabel.Location = New-Object System.Drawing.Point(24, 278)
$workingLabel.Size = New-Object System.Drawing.Size(190, 20)
$form.Controls.Add($workingLabel)
$workingBox = New-Object System.Windows.Forms.TextBox
$workingBox.Location = New-Object System.Drawing.Point(24, 300)
$workingBox.Size = New-Object System.Drawing.Size(490, 25)
$workingBox.Anchor = 'Top,Left,Right'
$form.Controls.Add($workingBox)
$workingBrowse = New-Object System.Windows.Forms.Button
$workingBrowse.Text = 'Browse...'
$workingBrowse.Location = New-Object System.Drawing.Point(526, 298)
$workingBrowse.Size = New-Object System.Drawing.Size(98, 28)
$workingBrowse.Anchor = 'Top,Right'
$form.Controls.Add($workingBrowse)

$iconLabel = New-Object System.Windows.Forms.Label
$iconLabel.Text = 'Icon file (optional: .ico, .exe, or .dll)'
$iconLabel.Location = New-Object System.Drawing.Point(24, 337)
$iconLabel.Size = New-Object System.Drawing.Size(300, 20)
$form.Controls.Add($iconLabel)
$iconBox = New-Object System.Windows.Forms.TextBox
$iconBox.Location = New-Object System.Drawing.Point(24, 359)
$iconBox.Size = New-Object System.Drawing.Size(490, 25)
$iconBox.Anchor = 'Top,Left,Right'
$form.Controls.Add($iconBox)
$iconBrowse = New-Object System.Windows.Forms.Button
$iconBrowse.Text = 'Browse...'
$iconBrowse.Location = New-Object System.Drawing.Point(526, 357)
$iconBrowse.Size = New-Object System.Drawing.Size(98, 28)
$iconBrowse.Anchor = 'Top,Right'
$form.Controls.Add($iconBrowse)

$destinations = New-Object System.Windows.Forms.GroupBox
$destinations.Text = 'Create shortcuts in'
$destinations.Location = New-Object System.Drawing.Point(24, 399)
$destinations.Size = New-Object System.Drawing.Size(405, 76)
$form.Controls.Add($destinations)
$desktopCheck = New-Object System.Windows.Forms.CheckBox
$desktopCheck.Text = 'Desktop'
$desktopCheck.Checked = $true
$desktopCheck.Location = New-Object System.Drawing.Point(16, 29)
$desktopCheck.Size = New-Object System.Drawing.Size(120, 25)
$destinations.Controls.Add($desktopCheck)
$startMenuCheck = New-Object System.Windows.Forms.CheckBox
$startMenuCheck.Text = 'Start Menu'
$startMenuCheck.Checked = $true
$startMenuCheck.Location = New-Object System.Drawing.Point(158, 29)
$startMenuCheck.Size = New-Object System.Drawing.Size(140, 25)
$destinations.Controls.Add($startMenuCheck)

$adminCheck = New-Object System.Windows.Forms.CheckBox
$adminCheck.Text = 'Run as administrator'
$adminCheck.Location = New-Object System.Drawing.Point(445, 410)
$adminCheck.Size = New-Object System.Drawing.Size(185, 25)
$adminCheck.Anchor = 'Top,Right'
$form.Controls.Add($adminCheck)
$adminNote = New-Object System.Windows.Forms.Label
$adminNote.Text = 'Prompts for Windows elevation when opened.'
$adminNote.Location = New-Object System.Drawing.Point(445, 436)
$adminNote.Size = New-Object System.Drawing.Size(185, 38)
$adminNote.Anchor = 'Top,Right'
$adminNote.ForeColor = [System.Drawing.Color]::FromArgb(85, 99, 115)
$form.Controls.Add($adminNote)

$statusLabel = New-Object System.Windows.Forms.Label
$statusLabel.Text = 'Shortcuts are created only after you confirm the summary.'
$statusLabel.Location = New-Object System.Drawing.Point(24, 488)
$statusLabel.Size = New-Object System.Drawing.Size(600, 24)
$statusLabel.Anchor = 'Bottom,Left,Right'
$statusLabel.ForeColor = [System.Drawing.Color]::FromArgb(85, 99, 115)
$form.Controls.Add($statusLabel)

$createButton = New-Object System.Windows.Forms.Button
$createButton.Text = 'Create shortcuts'
$createButton.Location = New-Object System.Drawing.Point(408, 516)
$createButton.Size = New-Object System.Drawing.Size(124, 32)
$createButton.BackColor = [System.Drawing.Color]::FromArgb(37, 99, 235)
$createButton.ForeColor = [System.Drawing.Color]::White
$createButton.FlatStyle = 'Flat'
$createButton.FlatAppearance.BorderSize = 0
$createButton.Anchor = 'Bottom,Right'
$form.Controls.Add($createButton)
$cancelButton = New-Object System.Windows.Forms.Button
$cancelButton.Text = 'Cancel'
$cancelButton.Location = New-Object System.Drawing.Point(542, 516)
$cancelButton.Size = New-Object System.Drawing.Size(82, 32)
$cancelButton.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
$cancelButton.Anchor = 'Bottom,Right'
$form.Controls.Add($cancelButton)
$form.AcceptButton = $createButton
$form.CancelButton = $cancelButton

$targetBrowse.Add_Click({
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    try {
        $dialog.Title = 'Select the file to launch'
        $dialog.CheckFileExists = $true
        $dialog.Multiselect = $false
        if ($dialog.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK) {
            $targetBox.Text = $dialog.FileName
            if ([string]::IsNullOrWhiteSpace($workingBox.Text)) {
                $workingBox.Text = [System.IO.Path]::GetDirectoryName($dialog.FileName)
            }
        }
    } finally {
        $dialog.Dispose()
    }
})

$workingBrowse.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    try {
        $dialog.Description = 'Choose the folder used as the shortcut working directory'
        if (Test-Path -LiteralPath $workingBox.Text -PathType Container) { $dialog.SelectedPath = $workingBox.Text }
        if ($dialog.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK) { $workingBox.Text = $dialog.SelectedPath }
    } finally {
        $dialog.Dispose()
    }
})

$iconBrowse.Add_Click({
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    try {
        $dialog.Title = 'Select an icon file'
        $dialog.Filter = 'Icon and executable files (*.ico;*.exe;*.dll)|*.ico;*.exe;*.dll|All files (*.*)|*.*'
        $dialog.CheckFileExists = $true
        $dialog.Multiselect = $false
        if ($dialog.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK) { $iconBox.Text = $dialog.FileName }
    } finally {
        $dialog.Dispose()
    }
})

$createButton.Add_Click({
    $stagingPath = $null
    $committed = New-Object System.Collections.Generic.List[string]
    $backups = @{}
    try {
        $shortcutName = $nameBox.Text.Trim()
        if ([string]::IsNullOrWhiteSpace($shortcutName) -or $shortcutName -in @('.', '..') -or
            $shortcutName.IndexOfAny([System.IO.Path]::GetInvalidFileNameChars()) -ge 0 -or
            [System.IO.Path]::GetFileName($shortcutName) -ne $shortcutName) {
            throw 'Enter a shortcut name without path separators or reserved filename characters.'
        }

        $targetText = [Environment]::ExpandEnvironmentVariables($targetBox.Text.Trim().Trim('"'))
        if ([string]::IsNullOrWhiteSpace($targetText)) { throw 'Choose a target file.' }
        $targetPath = [System.IO.Path]::GetFullPath($targetText)
        if (-not (Test-Path -LiteralPath $targetPath -PathType Leaf)) { throw "Target file not found:`r`n$targetPath" }

        $workingText = [Environment]::ExpandEnvironmentVariables($workingBox.Text.Trim().Trim('"'))
        if ([string]::IsNullOrWhiteSpace($workingText)) { $workingText = [System.IO.Path]::GetDirectoryName($targetPath) }
        $workingPath = [System.IO.Path]::GetFullPath($workingText)
        if (-not (Test-Path -LiteralPath $workingPath -PathType Container)) { throw "Start in folder not found:`r`n$workingPath" }

        $iconPath = $null
        if (-not [string]::IsNullOrWhiteSpace($iconBox.Text)) {
            $iconPath = [System.IO.Path]::GetFullPath([Environment]::ExpandEnvironmentVariables($iconBox.Text.Trim().Trim('"')))
            if (-not (Test-Path -LiteralPath $iconPath -PathType Leaf)) { throw "Icon file not found:`r`n$iconPath" }
            if ([System.IO.Path]::GetExtension($iconPath) -notin @('.ico', '.exe', '.dll')) {
                throw 'Choose an .ico, .exe, or .dll file for the shortcut icon.'
            }
            if ([System.IO.Path]::GetExtension($iconPath) -eq '.ico') {
                $icon = New-Object System.Drawing.Icon($iconPath)
                $icon.Dispose()
            }
        }

        $launchTarget = $targetPath
        $launchArguments = $argumentsBox.Text.Trim()
        if ([System.IO.Path]::GetExtension($targetPath) -ieq '.ps1') {
            $launchTarget = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
            $launchArguments = '-NoProfile -ExecutionPolicy Bypass -File "' + $targetPath + '"' + $(if ($launchArguments) { ' ' + $launchArguments })
        }

        $destinationsToCreate = New-Object System.Collections.Generic.List[object]
        if ($desktopCheck.Checked) {
            $desktopPath = [Environment]::GetFolderPath([Environment+SpecialFolder]::DesktopDirectory)
            if ([string]::IsNullOrWhiteSpace($desktopPath) -or -not (Test-Path -LiteralPath $desktopPath -PathType Container)) {
                throw 'Windows did not provide an available Desktop folder for the current user.'
            }
            $destinationsToCreate.Add([pscustomobject]@{ Path=(Join-Path $desktopPath ($shortcutName + '.lnk')); Label='Desktop' })
        }
        if ($startMenuCheck.Checked) {
            $programsPath = [Environment]::GetFolderPath([Environment+SpecialFolder]::Programs)
            if ([string]::IsNullOrWhiteSpace($programsPath)) { throw 'Windows did not provide a Start Menu folder for the current user.' }
            if (-not (Test-Path -LiteralPath $programsPath -PathType Container)) {
                New-Item -ItemType Directory -Path $programsPath -Force | Out-Null
            }
            $destinationsToCreate.Add([pscustomobject]@{ Path=(Join-Path $programsPath ($shortcutName + '.lnk')); Label='Start Menu' })
        }
        if ($destinationsToCreate.Count -eq 0) { throw 'Select Desktop, Start Menu, or both as a destination.' }

        $overwritePaths = @($destinationsToCreate | Where-Object { Test-Path -LiteralPath $_.Path -PathType Leaf })
        $summary = "Name: $shortcutName`r`nTarget: $targetPath`r`nStart in: $workingPath`r`nArguments: $(if ($launchArguments) { $launchArguments } else { '(none)' })`r`nRun as administrator: $($adminCheck.Checked)`r`nDestinations:`r`n - " + (($destinationsToCreate | ForEach-Object { $_.Label + ': ' + $_.Path }) -join "`r`n - ")
        if ($overwritePaths.Count -gt 0) {
            $summary += "`r`n`r`nExisting shortcut(s) will be replaced:`r`n - " + ($overwritePaths -join "`r`n - ")
        }
        $confirm = [System.Windows.Forms.MessageBox]::Show($summary + "`r`n`r`nCreate these shortcuts?", 'Confirm shortcut creation', 'YesNo', 'Question')
        if ($confirm -ne [System.Windows.Forms.DialogResult]::Yes) { return }

        $createButton.Enabled = $false
        $form.UseWaitCursor = $true
        $stagingPath = Join-Path ([System.IO.Path]::GetTempPath()) ('DgShortcutCreator-' + [guid]::NewGuid().ToString('N'))
        $backupPath = Join-Path $stagingPath 'backups'
        New-Item -ItemType Directory -Path $backupPath -Force | Out-Null

        $index = 0
        foreach ($destination in $destinationsToCreate) {
            $stagedShortcut = Join-Path $stagingPath ("shortcut-{0}.lnk" -f $index)
            New-MyShortcut -OutputPath $stagedShortcut -Target $launchTarget -Arguments $launchArguments -WorkingDirectory $workingPath -Icon $iconPath -Description "Launch $shortcutName" -Elevate ([bool]$adminCheck.Checked)
            $destination | Add-Member -NotePropertyName StagedPath -NotePropertyValue $stagedShortcut
            $index++
        }

        $index = 0
        foreach ($destination in $destinationsToCreate) {
            if (Test-Path -LiteralPath $destination.Path -PathType Leaf) {
                $backup = Join-Path $backupPath ("shortcut-{0}.bak" -f $index)
                Copy-Item -LiteralPath $destination.Path -Destination $backup -Force
                $backups[$destination.Path] = $backup
            }
            $committed.Add($destination.Path)
            Copy-Item -LiteralPath $destination.StagedPath -Destination $destination.Path -Force
            $index++
        }

        $statusLabel.Text = 'Shortcut creation completed successfully.'
        [System.Windows.Forms.MessageBox]::Show("Created shortcut(s):`r`n" + (($destinationsToCreate | ForEach-Object { $_.Path }) -join "`r`n"), 'Shortcuts created', 'OK', 'Information') | Out-Null
    } catch {
        $operationError = $_.Exception.Message
        $rollbackErrors = New-Object System.Collections.Generic.List[string]
        for ($index = $committed.Count - 1; $index -ge 0; $index--) {
            $destination = $committed[$index]
            try {
                if (Test-Path -LiteralPath $destination -PathType Leaf) { Remove-Item -LiteralPath $destination -Force }
                if ($backups.ContainsKey($destination)) { Copy-Item -LiteralPath $backups[$destination] -Destination $destination -Force }
            } catch {
                $rollbackErrors.Add("$destination - $($_.Exception.Message)")
            }
        }
        if ($rollbackErrors.Count -gt 0) {
            $operationError += "`r`n`r`nSome previous shortcuts could not be restored:`r`n" + ($rollbackErrors -join "`r`n")
        }
        $statusLabel.Text = 'Shortcut creation failed.'
        [System.Windows.Forms.MessageBox]::Show($operationError, 'Shortcut creation failed', 'OK', 'Error') | Out-Null
    } finally {
        $form.UseWaitCursor = $false
        $createButton.Enabled = $true
        if ($stagingPath -and (Test-Path -LiteralPath $stagingPath -PathType Container)) {
            Remove-Item -LiteralPath $stagingPath -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
})

$form.Add_Shown({ $nameBox.Select() })
[void]$form.ShowDialog()
$form.Dispose()
