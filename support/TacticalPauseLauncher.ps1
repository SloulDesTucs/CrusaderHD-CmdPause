# CrusaderHD - CmdPause - portable community launcher
# The patch is applied to the selected game's memory only. Game files are not edited.
param([switch]$ValidateOnly)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
[void][System.Reflection.Assembly]::LoadFrom((Join-Path $PSScriptRoot 'Hotkeys.exe'))

$script:Builds = @(
    [pscustomobject]@{ Name = 'Stronghold Crusader'; Exe = 'Stronghold Crusader.exe'; Key = 'standard' },
    [pscustomobject]@{ Name = 'Stronghold Crusader Extreme'; Exe = 'Stronghold_Crusader_Extreme.exe'; Key = 'extreme' }
)
$script:SettingsDirectory = Join-Path $env:LOCALAPPDATA 'StrongholdCrusaderTacticalPause'
$script:SettingsFile = Join-Path $script:SettingsDirectory 'settings.json'
$script:GameDirectory = ''

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Runtime.InteropServices;

public static class CrusaderTPMemoryPatch
{
    private const uint ProcessVmOperation = 0x0008;
    private const uint ProcessVmRead = 0x0010;
    private const uint ProcessVmWrite = 0x0020;
    private const uint PageExecuteReadWrite = 0x40;

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern IntPtr OpenProcess(uint access, bool inheritHandle, int processId);
    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool ReadProcessMemory(IntPtr process, IntPtr address, byte[] buffer, UIntPtr size, out UIntPtr read);
    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool WriteProcessMemory(IntPtr process, IntPtr address, byte[] buffer, UIntPtr size, out UIntPtr written);
    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool VirtualProtectEx(IntPtr process, IntPtr address, UIntPtr size, uint protection, out uint oldProtection);
    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool FlushInstructionCache(IntPtr process, IntPtr address, UIntPtr size);
    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool CloseHandle(IntPtr handle);

    private sealed class PatchPoint
    {
        public int Va;
        public byte[] Expected;
        public PatchPoint(int va, byte[] expected) { Va = va; Expected = expected; }
    }
    private sealed class AppliedPatch
    {
        public IntPtr Address;
        public byte[] Original;
        public AppliedPatch(IntPtr address, byte[] original) { Address = address; Original = original; }
    }

    public static string Apply(int processId, string build)
    {
        Process game = Process.GetProcessById(processId);
        long imageBase = game.MainModule.BaseAddress.ToInt64();
        List<PatchPoint> points = new List<PatchPoint>();
        if (build == "standard")
        {
            points.Add(new PatchPoint(0x00434908, new byte[] { 0x0f, 0x85, 0x96, 0x2f, 0x00, 0x00 }));
            points.Add(new PatchPoint(0x0044446a, new byte[] { 0x0f, 0x85, 0xe8, 0x02, 0x00, 0x00 }));
            // Allow Reports (UI actions 0x47-0x4f) while paused; simulation gates stay intact.
            points.Add(new PatchPoint(0x00444eba, new byte[] { 0x0f, 0x85, 0xbd, 0x02, 0x00, 0x00 }));
            // Allow placement previews and commands, including Dig moat, while paused.
            points.Add(new PatchPoint(0x004451e4, new byte[] { 0x0f, 0x85, 0xda, 0x15, 0x00, 0x00 }));
            points.Add(new PatchPoint(0x00463326, new byte[] { 0x75, 0xf1 }));
        }
        else if (build == "extreme")
        {
            points.Add(new PatchPoint(0x00434b48, new byte[] { 0x0f, 0x85, 0x96, 0x2f, 0x00, 0x00 }));
            points.Add(new PatchPoint(0x0044469a, new byte[] { 0x0f, 0x85, 0xe8, 0x02, 0x00, 0x00 }));
            // Extreme uses the same Reports handler with a different code address.
            points.Add(new PatchPoint(0x004450ea, new byte[] { 0x0f, 0x85, 0xbd, 0x02, 0x00, 0x00 }));
            // Equivalent placement-input gate in Extreme; no simulation tick is enabled.
            points.Add(new PatchPoint(0x00445414, new byte[] { 0x0f, 0x85, 0xda, 0x15, 0x00, 0x00 }));
            points.Add(new PatchPoint(0x00463536, new byte[] { 0x75, 0xf1 }));
            points.Add(new PatchPoint(0x00463c51, new byte[] { 0x75, 0x45 }));
        }
        else throw new InvalidOperationException("The selected game build is not supported.");

        IntPtr handle = OpenProcess(ProcessVmOperation | ProcessVmRead | ProcessVmWrite, false, processId);
        if (handle == IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error(), "Windows would not allow the launcher to access the game process.");
        List<AppliedPatch> applied = new List<AppliedPatch>();
        try
        {
            // Check every site first. An update or another game version is never patched blindly.
            foreach (PatchPoint point in points)
            {
                IntPtr address = new IntPtr(imageBase + (point.Va - 0x00400000));
                byte[] actual = new byte[point.Expected.Length];
                UIntPtr read;
                if (!ReadProcessMemory(handle, address, actual, new UIntPtr((uint)actual.Length), out read) || read.ToUInt64() != (ulong)actual.Length)
                    throw new Win32Exception(Marshal.GetLastWin32Error(), "Could not inspect the game code at 0x" + point.Va.ToString("X8") + ".");
                if (!Equal(actual, point.Expected))
                    throw new InvalidOperationException("This executable does not match the supported game build. No patch was applied. Check for a game update or choose the other version.");
            }

            foreach (PatchPoint point in points)
            {
                IntPtr address = new IntPtr(imageBase + (point.Va - 0x00400000));
                byte[] original = new byte[point.Expected.Length];
                UIntPtr read;
                if (!ReadProcessMemory(handle, address, original, new UIntPtr((uint)original.Length), out read) || read.ToUInt64() != (ulong)original.Length)
                    throw new Win32Exception(Marshal.GetLastWin32Error(), "Could not re-read the game code before patching.");
                UIntPtr size = new UIntPtr((uint)original.Length);
                uint oldProtection;
                if (!VirtualProtectEx(handle, address, size, PageExecuteReadWrite, out oldProtection))
                    throw new Win32Exception(Marshal.GetLastWin32Error(), "Could not prepare the game code for the temporary patch.");

                applied.Add(new AppliedPatch(address, original));
                byte[] nops = new byte[original.Length];
                for (int i = 0; i < nops.Length; i++) nops[i] = 0x90;
                UIntPtr written;
                bool writeOk = WriteProcessMemory(handle, address, nops, size, out written) && written.ToUInt64() == (ulong)nops.Length;
                VirtualProtectEx(handle, address, size, oldProtection, out oldProtection);
                if (!writeOk) throw new Win32Exception(Marshal.GetLastWin32Error(), "Could not apply the temporary patch.");
                FlushInstructionCache(handle, address, size);
            }
            return "Tactical pause patch applied to this game session.";
        }
        catch
        {
            // If a write fails part-way through, restore all sites already touched.
            for (int i = applied.Count - 1; i >= 0; i--)
            {
                AppliedPatch item = applied[i];
                UIntPtr size = new UIntPtr((uint)item.Original.Length);
                uint oldProtection;
                if (VirtualProtectEx(handle, item.Address, size, PageExecuteReadWrite, out oldProtection))
                {
                    UIntPtr written;
                    WriteProcessMemory(handle, item.Address, item.Original, size, out written);
                    VirtualProtectEx(handle, item.Address, size, oldProtection, out oldProtection);
                    FlushInstructionCache(handle, item.Address, size);
                }
            }
            throw;
        }
        finally { CloseHandle(handle); }
    }

    private static bool Equal(byte[] left, byte[] right)
    {
        if (left.Length != right.Length) return false;
        for (int i = 0; i < left.Length; i++) if (left[i] != right[i]) return false;
        return true;
    }
}
'@

function Test-GameFolder([string]$Path) {
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    foreach ($game in $script:Builds) {
        if (-not (Test-Path -LiteralPath (Join-Path $Path $game.Exe) -PathType Leaf)) { return $false }
    }
    return $true
}

. (Join-Path $PSScriptRoot 'GameDiscovery.ps1')

function Save-Settings {
    try {
        if (-not (Test-Path -LiteralPath $script:SettingsDirectory)) {
            New-Item -ItemType Directory -Path $script:SettingsDirectory -Force | Out-Null
        }
        @{ gameDirectory = $script:GameDirectory } | ConvertTo-Json | Set-Content -LiteralPath $script:SettingsFile -Encoding UTF8
    } catch { }
}

function New-LogoBitmap {
    $bitmap = [System.Drawing.Bitmap]::new(68, 68)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $gold = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(220, 177, 89))
    $light = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(244, 232, 204))
    $graphics.FillEllipse($gold, 2, 2, 64, 64)
    $graphics.FillRectangle($light, 17, 31, 34, 23)
    $graphics.FillRectangle($light, 14, 24, 9, 13)
    $graphics.FillRectangle($light, 29, 20, 10, 17)
    $graphics.FillRectangle($light, 45, 24, 9, 13)
    $dark = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(31, 39, 50))
    $graphics.FillRectangle($dark, 28, 42, 11, 12)
    $dark.Dispose()
    $graphics.Dispose()
    $gold.Dispose()
    $light.Dispose()
    return $bitmap
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'CrusaderHD - CmdPause'
$form.StartPosition = 'CenterScreen'
$form.ClientSize = New-Object System.Drawing.Size(720, 500)
$form.MinimumSize = New-Object System.Drawing.Size(736, 539)
$form.BackColor = [System.Drawing.Color]::FromArgb(245, 243, 237)
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$appIconBitmap = New-LogoBitmap
$form.Icon = [System.Drawing.Icon]::FromHandle($appIconBitmap.GetHicon())

$header = New-Object System.Windows.Forms.Panel
$header.Location = New-Object System.Drawing.Point(0, 0)
$header.Size = New-Object System.Drawing.Size(720, 132)
$header.BackColor = [System.Drawing.Color]::FromArgb(31, 39, 50)
$form.Controls.Add($header)

$logo = New-Object System.Windows.Forms.PictureBox
$logo.Image = New-LogoBitmap
$logo.SizeMode = 'CenterImage'
$logo.Location = New-Object System.Drawing.Point(24, 29)
$logo.Size = New-Object System.Drawing.Size(68, 68)
$header.Controls.Add($logo)

$title = New-Object System.Windows.Forms.Label
$title.Text = 'Crusader HD'
$title.Font = New-Object System.Drawing.Font('Segoe UI Semibold', 20, [System.Drawing.FontStyle]::Bold)
$title.ForeColor = [System.Drawing.Color]::FromArgb(249, 246, 238)
$title.AutoSize = $true
$title.Location = New-Object System.Drawing.Point(112, 34)
$header.Controls.Add($title)

$subtitle = New-Object System.Windows.Forms.Label
$subtitle.Text = 'CmdPause'
$subtitle.Font = New-Object System.Drawing.Font('Segoe UI Semibold', 15, [System.Drawing.FontStyle]::Bold)
$subtitle.ForeColor = [System.Drawing.Color]::FromArgb(245, 199, 66)
$subtitle.AutoSize = $true
$subtitle.Location = New-Object System.Drawing.Point(115, 76)
$header.Controls.Add($subtitle)

$about = New-Object System.Windows.Forms.Button
$about.Text = 'About'
$about.Location = [System.Drawing.Point]::new(600, 20)
$about.Size = [System.Drawing.Size]::new(90, 32)
$about.FlatStyle = 'Flat'
$about.ForeColor = [System.Drawing.Color]::FromArgb(245, 199, 66)
$about.BackColor = $header.BackColor
$about.Add_Click({
    $dialog = [CmdPause.AboutDialog]::new()
    try { [void]$dialog.ShowDialog($form) } finally { $dialog.Dispose() }
})
$header.Controls.Add($about)

$pathField = New-Object System.Windows.Forms.Panel
$pathField.Location = New-Object System.Drawing.Point(30, 202)
$pathField.Size = New-Object System.Drawing.Size(660, 32)
$pathField.BackColor = [System.Drawing.Color]::White
$pathField.BorderStyle = 'FixedSingle'
$pathField.TabIndex = 1
$form.Controls.Add($pathField)
$pathBox = New-Object System.Windows.Forms.TextBox
$pathBox.Location = New-Object System.Drawing.Point(8, 3)
$pathBox.Size = New-Object System.Drawing.Size(594, 20)
$pathBox.ReadOnly = $true
$pathBox.Font = New-Object System.Drawing.Font('Segoe UI', 9)
$pathBox.BackColor = [System.Drawing.Color]::White
$pathBox.BorderStyle = 'None'
$pathBox.TabIndex = 0
$pathBox.AccessibleName = 'Game installation path'
$pathField.Controls.Add($pathBox)

$browse = New-Object System.Windows.Forms.Button
$browse.Text = '...'
$browse.AccessibleName = 'Browse for game installation'
$browse.TabIndex = 1
$browse.FlatAppearance.BorderSize = 0
$browse.Location = New-Object System.Drawing.Point(614, 0)
$browse.Size = New-Object System.Drawing.Size(44, 30)
$browse.FlatStyle = 'Flat'
$browse.BackColor = [System.Drawing.Color]::FromArgb(231, 228, 219)
$browse.ForeColor = [System.Drawing.Color]::FromArgb(50, 55, 60)
$pathField.Controls.Add($browse)
$pathField.Height = $pathBox.PreferredHeight + 8
$browse.Height = $pathField.ClientSize.Height

$section2 = New-Object System.Windows.Forms.Label
$section2.Text = 'CHOOSE YOUR GAME'
$section2.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
$section2.ForeColor = [System.Drawing.Color]::FromArgb(54, 61, 68)
$section2.AutoSize = $true
$section2.Location = New-Object System.Drawing.Point(28, 158)
$form.Controls.Add($section2)

$gamePicker = New-Object System.Windows.Forms.ComboBox
$gamePicker.DropDownStyle = 'DropDownList'
$gamePicker.Location = New-Object System.Drawing.Point(($section2.Right + 16), 153)
$gamePicker.TabIndex = 0
$gamePicker.Size = New-Object System.Drawing.Size(660, 32)
$gamePicker.Font = New-Object System.Drawing.Font('Segoe UI', 10)
[void]$gamePicker.Items.AddRange([object[]]@($script:Builds | ForEach-Object { $_.Name }))
$gamePicker.SelectedIndex = 0
$gameTextWidth = ($script:Builds | ForEach-Object {
    [System.Windows.Forms.TextRenderer]::MeasureText($_.Name, $gamePicker.Font).Width
} | Measure-Object -Maximum).Maximum
$gamePicker.Width = $gameTextWidth + [System.Windows.Forms.SystemInformation]::VerticalScrollBarWidth + 20
$gamePicker.DropDownWidth = $gamePicker.Width
$form.Controls.Add($gamePicker)

$status = New-Object System.Windows.Forms.Label
$status.Text = 'Select the folder containing both game executables.'
$status.Font = New-Object System.Drawing.Font('Segoe UI', 8.5)
$status.ForeColor = [System.Drawing.Color]::FromArgb(93, 99, 104)
$status.AutoEllipsis = $true
$status.Location = New-Object System.Drawing.Point(30, 400)
$status.Size = New-Object System.Drawing.Size(660, 24)
$form.Controls.Add($status)

$launch = New-Object System.Windows.Forms.Button
$launch.Text = "Save`r`n&`r`nPlay"
$launch.UseMnemonic = $false
$launch.Location = New-Object System.Drawing.Point(527, 445)
$launch.Size = New-Object System.Drawing.Size(163, 40)
$launch.FlatStyle = 'Flat'
$launch.FlatAppearance.BorderSize = 0
$launch.BackColor = [System.Drawing.Color]::FromArgb(196, 148, 65)
$launch.ForeColor = [System.Drawing.Color]::White
$launch.Font = New-Object System.Drawing.Font('Segoe UI Semibold', 9, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($launch)
$form.AcceptButton = $launch

$browse.Add_Click({
    $picker = New-Object System.Windows.Forms.FolderBrowserDialog
    $picker.Description = 'Choose the folder containing both Stronghold Crusader executables.'
    $picker.ShowNewFolderButton = $false
    if ($script:GameDirectory -and (Test-Path -LiteralPath $script:GameDirectory)) { $picker.SelectedPath = $script:GameDirectory }
    if ($picker.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK) {
        if (Test-GameFolder $picker.SelectedPath) {
            $script:GameDirectory = $picker.SelectedPath
            $pathBox.Text = $script:GameDirectory
            $status.Text = 'Both game versions found. Ready to launch.'
            $status.ForeColor = [System.Drawing.Color]::FromArgb(45, 119, 84)
            Save-Settings
        } else {
            $status.Text = 'That folder must contain both supported game executables.'
            $status.ForeColor = [System.Drawing.Color]::FromArgb(174, 70, 58)
        }
    }
    $picker.Dispose()
})

$launch.Add_Click({
    if (-not (Test-GameFolder $script:GameDirectory)) {
        $status.Text = 'Choose the correct installation folder before launching.'
        $status.ForeColor = [System.Drawing.Color]::FromArgb(174, 70, 58)
        return
    }
    $selection = $script:Builds[$gamePicker.SelectedIndex]
    $exePath = Join-Path $script:GameDirectory $selection.Exe
    $launch.Enabled = $false
    $browse.Enabled = $false
    $gamePicker.Enabled = $false
    $status.Text = 'Starting the game and checking the supported build...'
    $status.ForeColor = [System.Drawing.Color]::FromArgb(93, 99, 104)
    $form.Refresh()
    try {
        $hotkeys.SaveCurrent()
        Save-Settings
        $process = Start-Process -FilePath $exePath -WorkingDirectory $script:GameDirectory -PassThru
        $patched = $false
        $lastError = ''
        for ($i = 0; $i -lt 40 -and -not $patched; $i++) {
            Start-Sleep -Milliseconds 250
            if ($process.HasExited) { throw 'The game closed before the launcher could patch it.' }
            try {
                [void][CrusaderTPMemoryPatch]::Apply($process.Id, $selection.Key)
                $patched = $true
            } catch [System.ComponentModel.Win32Exception] {
                $lastError = $_.Exception.Message
            }
        }
        if (-not $patched) {
            if ($lastError) { throw $lastError }
            throw 'Timed out while waiting for the game process.'
        }
        $status.Text = 'Starting the selected hotkey profile...'
        $form.Refresh()
        [void][CmdPause.Profiles]::Start($process.Id, $selection.Key)
        $status.Text = 'Pause patch and selected hotkey profile ready.'
        $status.ForeColor = [System.Drawing.Color]::FromArgb(45, 119, 84)
        $form.Refresh()
        Start-Sleep -Milliseconds 500
        $form.Close()
    } catch {
        $launch.Enabled = $true
        $browse.Enabled = $true
        $gamePicker.Enabled = $true
        $status.Text = 'Could not apply the patch. See the message for details.'
        $status.ForeColor = [System.Drawing.Color]::FromArgb(174, 70, 58)
        [System.Windows.Forms.MessageBox]::Show(
            "The game may still be open without the mod active.`n`n$($_.Exception.Message)`n`nThe launcher only patches recognized game code and does not edit the installed files.",
            'Tactical Pause could not start',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        ) | Out-Null
    }
})

# Restore the user's previous folder, or locate a common GOG install on first run.
try {
    if (Test-Path -LiteralPath $script:SettingsFile) {
        $saved = Get-Content -LiteralPath $script:SettingsFile -Raw | ConvertFrom-Json
        if (Test-GameFolder $saved.gameDirectory) { $script:GameDirectory = $saved.gameDirectory }
    }
} catch { }
if (-not $script:GameDirectory) { $script:GameDirectory = Find-GameFolder }
if ($script:GameDirectory) {
    $pathBox.Text = $script:GameDirectory
    $status.Text = 'Both game versions found. Ready to launch.'
    $status.ForeColor = [System.Drawing.Color]::FromArgb(45, 119, 84)
} else {
    $status.Text = 'Choose the folder containing both supported game executables.'
}

# The game selector controls the editor; every edit saves to that game's profile.
$form.ClientSize = [System.Drawing.Size]::new(720, 910)
$form.AutoScroll = $true
$hotkeys = [CmdPause.HotkeyPanel]::new()
$hotkeys.Location = [System.Drawing.Point]::new(30, 275)
$hotkeys.Size = [System.Drawing.Size]::new(660, 609)
$form.Controls.Add($hotkeys)
$status.Location = [System.Drawing.Point]::new(30, 241)
$launch.Location = [System.Drawing.Point]::new(561, 810)
$launch.Size = [System.Drawing.Size]::new(126, 74)
$hotkeys.LoadProfile($script:Builds[$gamePicker.SelectedIndex].Key)
$gamePicker.Add_SelectedIndexChanged({
    try {
        $hotkeys.LoadProfile($script:Builds[$gamePicker.SelectedIndex].Key)
        $launch.Enabled = $true
    } catch {
        $launch.Enabled = $false
        [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Could not load hotkey profile') | Out-Null
    }
})
if ($ValidateOnly) {
    $aboutCheck = [CmdPause.AboutDialog]::new()
    $aboutCheck.Dispose()
    $hotkeys.LoadProfile('extreme')
    $hotkeys.LoadProfile('standard')
    $form.Dispose()
    Write-Output 'Launcher and both hotkey editors constructed successfully.'
} else {
    $form.Height = [Math]::Min($form.Height, [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Height - 40)
    $hotkeys.Height = [Math]::Max(306, $form.ClientSize.Height - $hotkeys.Top - 26)
    $launch.Top = $hotkeys.Bottom - $launch.Height
    [void]$form.ShowDialog()
}


