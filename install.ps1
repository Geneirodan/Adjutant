param(
    [string]$InstallDirectory = (Join-Path $env:LOCALAPPDATA "Adjutant")
)

$ErrorActionPreference = "Stop"
$sourceDirectory = $PSScriptRoot
$sourceExecutable = Join-Path $sourceDirectory "dist\Adjutant.exe"
$installedExecutable = Join-Path $InstallDirectory "Adjutant.exe"
$installedUninstaller = Join-Path $InstallDirectory "uninstall.ps1"
$startupDirectory = [Environment]::GetFolderPath("Startup")
$shortcutPath = Join-Path $startupDirectory "Adjutant.lnk"
$programsDirectory = Join-Path ([Environment]::GetFolderPath("Programs")) "Adjutant"
$startMenuShortcutPath = Join-Path $programsDirectory "Adjutant.lnk"

New-Item -ItemType Directory -Path $InstallDirectory -Force | Out-Null

if (-not (Test-Path -LiteralPath $sourceExecutable)) {
    throw "Built application not found: $sourceExecutable. Run .\build.ps1 first."
}

Copy-Item -LiteralPath $sourceExecutable -Destination $installedExecutable -Force

$filesToCopy = @(
    "config.json",
    "README.md",
    "uninstall.ps1"
)

foreach ($file in $filesToCopy) {
    $sourcePath = Join-Path $sourceDirectory $file
    $targetPath = Join-Path $InstallDirectory $file

    if (-not (Test-Path -LiteralPath $sourcePath)) {
        throw "Required source file not found: $sourcePath"
    }

    if ($file -eq "config.json" -and (Test-Path -LiteralPath $targetPath)) {
        continue
    }

    Copy-Item -LiteralPath $sourcePath -Destination $targetPath -Force
}

$sourceAssistant = Join-Path $sourceDirectory "assistant"
$targetAssistant = Join-Path $InstallDirectory "assistant"
if (-not (Test-Path -LiteralPath $sourceAssistant)) {
    throw "Required source directory not found: $sourceAssistant"
}
New-Item -ItemType Directory -Path $targetAssistant -Force | Out-Null
Copy-Item -Path (Join-Path $sourceAssistant "*") -Destination $targetAssistant -Recurse -Force

$sourceAssets = Join-Path $sourceDirectory "assets"
$targetAssets = Join-Path $InstallDirectory "assets"
if (-not (Test-Path -LiteralPath $sourceAssets)) {
    throw "Required asset directory not found: $sourceAssets"
}
New-Item -ItemType Directory -Path $targetAssets -Force | Out-Null
Copy-Item -Path (Join-Path $sourceAssets "*") -Destination $targetAssets -Recurse -Force

if (-not (Test-Path -LiteralPath $installedExecutable)) {
    throw "Installed application not found: $installedExecutable"
}
if (-not (Test-Path -LiteralPath $installedUninstaller)) {
    throw "Uninstaller not found: $installedUninstaller"
}

$shell = New-Object -ComObject WScript.Shell
$iconFile = Join-Path $InstallDirectory "assets\adjutant.ico"

if (Test-Path -LiteralPath $shortcutPath) {
    Remove-Item -LiteralPath $shortcutPath -Force
    Write-Host "Removed legacy Startup shortcut."
}

New-Item -ItemType Directory -Path $programsDirectory -Force | Out-Null
$startMenuShortcut = $shell.CreateShortcut($startMenuShortcutPath)
$startMenuShortcut.TargetPath = $installedExecutable
$startMenuShortcut.Arguments = ""
$startMenuShortcut.WorkingDirectory = $InstallDirectory
$startMenuShortcut.Description = "Adjutant local Home Assistant voice assistant"
$startMenuShortcut.IconLocation = "$iconFile,0"
$startMenuShortcut.Save()

$runKeyPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$runCommand = "`"$installedExecutable`""
$uninstallKeyPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Adjutant"
$powershell = Join-Path $env:SystemRoot "System32\WindowsPowerShell\v1.0\powershell.exe"
$uninstallCommand = "`"$powershell`" -NoProfile -ExecutionPolicy Bypass -File `"$installedUninstaller`""

New-Item -Path $runKeyPath -Force | Out-Null
New-ItemProperty -Path $runKeyPath -Name "Adjutant" -Value $runCommand -PropertyType String -Force | Out-Null

if (-not (Test-Path -LiteralPath $startMenuShortcutPath)) {
    throw "Start Menu registration failed: $startMenuShortcutPath"
}

$registeredRunCommand = (Get-ItemProperty -Path $runKeyPath -Name "Adjutant").Adjutant
if ($registeredRunCommand -ne $runCommand) {
    throw "Registry startup registration failed."
}

New-Item -Path $uninstallKeyPath -Force | Out-Null
New-ItemProperty -Path $uninstallKeyPath -Name "DisplayName" -Value "Adjutant" -PropertyType String -Force | Out-Null
New-ItemProperty -Path $uninstallKeyPath -Name "DisplayVersion" -Value "1.0.0" -PropertyType String -Force | Out-Null
New-ItemProperty -Path $uninstallKeyPath -Name "Publisher" -Value "Adjutant" -PropertyType String -Force | Out-Null
New-ItemProperty -Path $uninstallKeyPath -Name "InstallLocation" -Value $InstallDirectory -PropertyType String -Force | Out-Null
New-ItemProperty -Path $uninstallKeyPath -Name "DisplayIcon" -Value $iconFile -PropertyType String -Force | Out-Null
New-ItemProperty -Path $uninstallKeyPath -Name "UninstallString" -Value $uninstallCommand -PropertyType String -Force | Out-Null
New-ItemProperty -Path $uninstallKeyPath -Name "NoModify" -Value 1 -PropertyType DWord -Force | Out-Null
New-ItemProperty -Path $uninstallKeyPath -Name "NoRepair" -Value 1 -PropertyType DWord -Force | Out-Null

Write-Host "Adjutant installed to: $InstallDirectory"
Write-Host "Start Menu shortcut created: $startMenuShortcutPath"
Write-Host "Registry startup entry created: HKCU\Software\Microsoft\Windows\CurrentVersion\Run\Adjutant"
Write-Host "Installed Apps entry created: HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\Adjutant"
Write-Host "Configure Home Assistant in: $(Join-Path $InstallDirectory 'config.json')"
