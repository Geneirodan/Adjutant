param(
    [string]$PythonPath = (Join-Path $PSScriptRoot ".venv\Scripts\python.exe"),
    [switch]$SkipDependencyInstall
)

$ErrorActionPreference = "Stop"
$sourceDirectory = $PSScriptRoot
$assetsDirectory = Join-Path $sourceDirectory "assets"
$outputDirectory = Join-Path $sourceDirectory "dist"
$workDirectory = Join-Path $sourceDirectory "build"
$executable = Join-Path $outputDirectory "Adjutant.exe"
$configFile = Join-Path $sourceDirectory "config.json"
$outputConfigFile = Join-Path $outputDirectory "config.json"

if (-not (Test-Path -LiteralPath $PythonPath)) {
    throw "Python executable not found: $PythonPath"
}

if (-not $SkipDependencyInstall) {
    & $PythonPath -m pip install -r (Join-Path $sourceDirectory "requirements.txt")
}

& $PythonPath -m pip install pyinstaller

$pyInstallerArguments = @(
    "--noconfirm",
    "--clean",
    "--onefile",
    "--windowed",
    "--name", "Adjutant",
    "--collect-all", "vosk",
    "--icon", (Join-Path $assetsDirectory "adjutant.ico"),
    "--add-data", "$assetsDirectory;assets",
    "--distpath", $outputDirectory,
    "--workpath", $workDirectory,
    "--specpath", $workDirectory,
    (Join-Path $sourceDirectory "tray.py")
)

& $PythonPath -m PyInstaller @pyInstallerArguments

if (-not (Test-Path -LiteralPath $executable)) {
    throw "Build failed: $executable"
}

Copy-Item -LiteralPath $configFile -Destination $outputConfigFile -Force

Write-Host "Built: $executable"
Write-Host "Configuration template: $outputConfigFile"
