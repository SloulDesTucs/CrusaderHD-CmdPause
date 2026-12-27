$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (!(Test-Path -LiteralPath $compiler)) {
    $compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
}
if (!(Test-Path -LiteralPath $compiler)) { throw 'Install the .NET Framework 4.x developer tools or enable the Windows .NET Framework component.' }
$dist = Join-Path $root 'dist'
$support = Join-Path $dist 'support'
New-Item -ItemType Directory -Force $support | Out-Null
foreach ($file in @('GameDiscovery.ps1','Hotkeys.cs','mod-info.json','StartLauncher.ps1','TacticalPauseLauncher.ps1','CrusaderHD - CmdPause.cs')) {
    Copy-Item -LiteralPath (Join-Path "$root\support" $file) -Destination $support -Force
}
Copy-Item -LiteralPath "$root\README.txt" -Destination $dist -Force
Copy-Item -LiteralPath "$root\LICENSE" -Destination "$dist\LICENSE" -Force
Copy-Item -LiteralPath "$root\LICENSE" -Destination "$support\LICENSE.txt" -Force
$previousLicense = Join-Path $dist 'LICENSE.txt'
if (Test-Path -LiteralPath $previousLicense -PathType Leaf) {
    Remove-Item -LiteralPath $previousLicense
}
Copy-Item -LiteralPath "$root\CHANGELOG.txt" -Destination $dist -Force
& $compiler /nologo /target:winexe "/out:$support\Hotkeys.exe" /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.Xml.dll "$root\support\Hotkeys.cs"
if ($LASTEXITCODE -ne 0) { throw 'Hotkeys compilation failed.' }
& $compiler /nologo /target:winexe "/out:$dist\CrusaderHD - CmdPause.exe" /reference:System.Windows.Forms.dll "$root\support\CrusaderHD - CmdPause.cs"
if ($LASTEXITCODE -ne 0) { throw 'Launcher compilation failed.' }
Write-Host "Built package in $dist"
