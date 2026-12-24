#Requires -Version 5.1
<#
.SYNOPSIS
Run the inactive-user report against three synthetic accounts and return its CSV rows.
#>
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string]$OutputPath = (Join-Path (Get-Location) 'SampleInactiveUsers.csv')
)

# Keep the replacement command inside this invocation, even when dot-sourced.
& {
    $ErrorActionPreference = 'Stop'
    function Get-SampleUser {
        param([switch]$All, [string[]]$Property)
        $now = [DateTimeOffset]::UtcNow
        foreach ($sample in @(
            @{Name = 'Recent'; Days = 2}
            @{Name = 'Dormant'; Days = 120}
            @{Name = 'NoHistory'; Days = $null}
        )) {
            $activity = if ($null -ne $sample.Days) {
                @{LastSuccessfulSignInDateTime = $now.AddDays(-$sample.Days)}
            }
            [pscustomobject]@{
                DisplayName       = $sample.Name
                UserPrincipalName = "$($sample.Name)@example.org"
                AccountEnabled    = $true
                SignInActivity    = $activity
            }
        }
    }
    Set-Alias -Name Get-MgUser -Value Get-SampleUser -Scope Local
    $report = Join-Path (Split-Path -Parent $PSScriptRoot) 'Users-who-have-not-logged-in-for-90-days.ps1'
    & $report -OutputPath $OutputPath -InactiveDays 90
    Import-Csv -LiteralPath $OutputPath
}
