#Requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string]$OutputPath = (Join-Path (Get-Location) 'MailboxStorageUsageReport.csv')
)

$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $OutputPath) {
    throw 'Output path already exists. Choose a new file to avoid overwriting a report.'
}
foreach ($command in @('Get-EXOMailbox', 'Get-EXOMailboxStatistics')) {
    if (-not (Get-Command $command -ErrorAction SilentlyContinue)) {
        throw 'Connect to Exchange Online using ExchangeOnlineManagement first.'
    }
}

$report = @(foreach ($mailbox in (Get-EXOMailbox -ResultSize Unlimited)) {
    $address = [string]$mailbox.PrimarySmtpAddress
    if ([string]::IsNullOrWhiteSpace($address)) {
        throw 'Mailbox returned without a primary SMTP address; report stopped.'
    }
    $stats = @(Get-EXOMailboxStatistics -PrimarySmtpAddress $address)
    if ($stats.Count -ne 1) {
        throw 'Expected exactly one mailbox statistics record; report stopped.'
    }
    [pscustomobject]@{
        DisplayName        = $mailbox.DisplayName
        PrimarySmtpAddress = $address
        ItemCount          = $stats[0].ItemCount
        TotalItemSize      = [string]$stats[0].TotalItemSize
    }
})
if ($report.Count -eq 0) {
    Write-Warning 'No mailboxes found. No report was written.'
    return
}
. (Join-Path $PSScriptRoot 'lib/ReportCsv.ps1')
$report | ConvertTo-SpreadsheetSafeReportRow | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8 -NoClobber
