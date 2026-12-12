$ErrorActionPreference = "Stop"

$envFile = Join-Path $PSScriptRoot ".env"
$python = Join-Path $PSScriptRoot ".venv\Scripts\pythonw.exe"
$program = Join-Path $PSScriptRoot "tray.py"

if (Test-Path -LiteralPath $envFile) {
    Get-Content -LiteralPath $envFile | ForEach-Object {
        $line = $_.Trim()
        if ($line -eq "" -or $line.StartsWith("#")) {
            return
        }

        $separator = $line.IndexOf("=")
        if ($separator -le 0) {
            throw "Invalid .env line: $line"
        }

        $name = $line.Substring(0, $separator).Trim()
        $value = $line.Substring($separator + 1).Trim()

        if ($value.Length -ge 2 -and
            (($value.StartsWith('"') -and $value.EndsWith('"')) -or
             ($value.StartsWith("'") -and $value.EndsWith("'")))) {
            $value = $value.Substring(1, $value.Length - 2)
        }

        [Environment]::SetEnvironmentVariable($name, $value, "Process")
    }
}

if (-not (Test-Path -LiteralPath $python)) {
    throw "Python windowless interpreter not found: $python"
}

& $python $program
exit $LASTEXITCODE
