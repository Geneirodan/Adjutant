param(
    [string]$InstallDirectory
)

$ErrorActionPreference = "Stop"

$localAppData = [Environment]::GetFolderPath("LocalApplicationData")
if ([string]::IsNullOrWhiteSpace($InstallDirectory)) {
    $InstallDirectory = Join-Path $localAppData "Adjutant"
}

$resolvedInstallDirectory = [System.IO.Path]::GetFullPath($InstallDirectory).TrimEnd('\')
$defaultInstallDirectory = [System.IO.Path]::GetFullPath(
    (Join-Path $localAppData "Adjutant")
).TrimEnd('\')

if ($resolvedInstallDirectory -ne $defaultInstallDirectory) {
    throw "For safety, uninstall is limited to the default directory: $defaultInstallDirectory"
}

if (-not (Test-Path -LiteralPath $resolvedInstallDirectory)) {
    Write-Host "Adjutant is not installed at: $resolvedInstallDirectory"
    exit 0
}

$confirmation = Read-Host "Remove Adjutant from ${resolvedInstallDirectory}? [y/N]"
if ($confirmation -notmatch '^(y|yes)$') {
    Write-Host "Uninstall cancelled."
    exit 0
}

$configPath = Join-Path $resolvedInstallDirectory "config.json"
$saveConfig = Read-Host "Save config.json before removal? [Y/n]"

if ($saveConfig -notmatch '^(n|no)$') {
    $backupRoot = Join-Path ([Environment]::GetFolderPath("Desktop")) "Adjutant-backup"
    $backupDirectory = Join-Path $backupRoot (Get-Date -Format "yyyyMMdd-HHmmss")
    New-Item -ItemType Directory -Path $backupDirectory -Force | Out-Null

    if (Test-Path -LiteralPath $configPath) {
        Copy-Item -LiteralPath $configPath -Destination $backupDirectory
    }
    Write-Host "Configuration backup created at: $backupDirectory"
}

$startupDirectory = [Environment]::GetFolderPath("Startup")
$shortcutPath = Join-Path $startupDirectory "Adjutant.lnk"
$programsDirectory = Join-Path ([Environment]::GetFolderPath("Programs")) "Adjutant"
$startMenuShortcutPath = Join-Path $programsDirectory "Adjutant.lnk"
if (Test-Path -LiteralPath $shortcutPath) {
    Remove-Item -LiteralPath $shortcutPath -Force
    Write-Host "Removed Startup shortcut."
}

if (Test-Path -LiteralPath $programsDirectory) {
    Remove-Item -LiteralPath $programsDirectory -Recurse -Force
    Write-Host "Removed Start Menu entry."
}

$runKeyPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
if (Get-ItemProperty -Path $runKeyPath -Name "Adjutant" -ErrorAction SilentlyContinue) {
    Remove-ItemProperty -Path $runKeyPath -Name "Adjutant" -Force
    Write-Host "Removed registry startup entry."
}

$uninstallKeyPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Adjutant"
if (Test-Path -LiteralPath $uninstallKeyPath) {
    Remove-Item -LiteralPath $uninstallKeyPath -Recurse -Force
    Write-Host "Removed Installed Apps entry."
}

Remove-Item -LiteralPath $resolvedInstallDirectory -Recurse -Force
Write-Host "Adjutant uninstalled."
