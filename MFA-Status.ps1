#Requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string]$OutputPath = (Join-Path (Get-Location) 'MFARegistrationReport.csv')
)

$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $OutputPath) {
    throw 'Output path already exists. Choose another file.'
}
# Requires a previously authorized Graph session (AuditLog.Read.All).
$report = @(Get-MgReportAuthenticationMethodUserRegistrationDetail -All |
    ForEach-Object {
        [pscustomobject]@{
            UserPrincipalName = $_.UserPrincipalName
            DisplayName       = $_.UserDisplayName
            IsMfaRegistered   = $_.IsMfaRegistered
            IsMfaCapable      = $_.IsMfaCapable
            MethodsRegistered = ($_.MethodsRegistered -join ';')
        }
    })
if ($report.Count -eq 0) {
    Write-Warning 'No matching records. No report was written.'
    return
}
. (Join-Path $PSScriptRoot 'lib/ReportCsv.ps1')
$report | ConvertTo-SpreadsheetSafeReportRow | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8 -NoClobber
