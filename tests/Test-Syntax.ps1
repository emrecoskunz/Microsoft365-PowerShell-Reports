# Offline parser checks: no credentials or Microsoft 365 connections required.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$failed = $false
foreach ($file in (Get-ChildItem -LiteralPath $root -Filter '*.ps1' -File -Recurse)) {
    $tokens = $null
    $errors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile(
        $file.FullName, [ref]$tokens, [ref]$errors
    )
    if ($errors.Count -gt 0) {
        $failed = $true
        foreach ($parseError in $errors) {
            Write-Host "$($file.Name): $($parseError.Message)"
        }
    } else {
        Write-Host "PASS: $($file.Name)"
    }
}
if ($failed) { exit 1 }
