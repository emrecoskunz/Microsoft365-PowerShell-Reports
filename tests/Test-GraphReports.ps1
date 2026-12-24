# Offline behavior checks using synthetic cmdlet stand-ins.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
# Brackets exercise literal path handling even on a plain CI runner.
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('report [test] ' + [Guid]::NewGuid().ToString())
$null = New-Item -ItemType Directory -Path $tmp
function Assert-That([bool]$Condition, [string]$Message) {
    if (-not $Condition) { throw $Message }
}
function Get-MgReportAuthenticationMethodUserRegistrationDetail {
    param([switch]$All)
    if (-not $All) { throw 'Expected pagination' }
    [pscustomobject]@{UserPrincipalName='test@example.com'; UserDisplayName='=1+1'; IsMfaRegistered=$true; IsMfaCapable=$true; MethodsRegistered=@('exampleMethod')}
}
function Get-MgUser {
    param([switch]$All, [string[]]$Property)
    if (-not $All -or ($Property -join ',') -notmatch 'SignInActivity') { throw 'Expected requested activity and pagination' }
    [pscustomobject]@{DisplayName='Recent'; UserPrincipalName='recent@example.com'; AccountEnabled=$true; SignInActivity=@{LastSuccessfulSignInDateTime=[DateTimeOffset]::UtcNow.AddDays(-1)}}
    [pscustomobject]@{DisplayName='Old'; UserPrincipalName='old@example.com'; AccountEnabled=$true; SignInActivity=@{LastSuccessfulSignInDateTime=[DateTimeOffset]::UtcNow.AddDays(-100);LastSignInDateTime=[DateTimeOffset]::UtcNow}}
    [pscustomobject]@{DisplayName='Unknown'; UserPrincipalName='unknown@example.com'; AccountEnabled=$true; SignInActivity=$null}
}
function Get-MgAuditLogSignIn {
    param([switch]$All, [string]$Filter)
    if (-not $All -or $Filter -notmatch '^createdDateTime ge ') { throw 'Expected bounded paginated query' }
    $timestamp = $Filter.Substring('createdDateTime ge '.Length)
    $cutoff = [DateTimeOffset]::ParseExact($timestamp, "yyyy-MM-dd'T'HH:mm:ss'Z'",
        [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AssumeUniversal)
    Assert-That ([Math]::Abs(($cutoff - [DateTimeOffset]::UtcNow.AddDays(-7)).TotalSeconds) -lt 60) 'Expected a Gregorian UTC cutoff seven days ago'
    [pscustomobject]@{CreatedDateTime=[DateTimeOffset]::UtcNow; UserPrincipalName='test@example.com'; UserDisplayName='Test'; AppDisplayName='Example'; IPAddress='192.0.2.1'; Location=@{CountryOrRegion='XX'}; Status=@{ErrorCode=0}}
}
try {
    $preview = Join-Path $root 'examples/Preview-InactiveUsers.ps1'
    $samplePath = Join-Path $tmp 'preview.csv'
    $sample = @(& {
        $WarningPreference = 'Stop'
        & $preview -OutputPath $samplePath
    })
    $header = Get-Content -LiteralPath $samplePath -TotalCount 1
    Assert-That ($header -notmatch '^#TYPE') 'The first CSV line must be the header on every PowerShell version'
    Assert-That ($sample.Count -eq 2) 'Expected two sample rows'
    Assert-That (($sample | Where-Object DisplayName -eq 'Dormant').Status -eq 'Inactive') 'Dormant sample missing'
    Assert-That (($sample | Where-Object DisplayName -eq 'NoHistory').Status -eq 'Unknown') 'Missing history must stay unknown'
    Assert-That ((Get-Command Get-MgUser).CommandType -eq 'Function') 'Sample alias leaked into caller'
    $blocked = $false
    try { & $preview -OutputPath $samplePath } catch { $blocked = $_.Exception.Message -match 'already exists' }
    Assert-That $blocked 'Preview must refuse an existing CSV'
    $mfa = Join-Path $tmp 'mfa.csv'
    & (Join-Path $root 'MFA-Status.ps1') -OutputPath $mfa
    $m = Import-Csv -LiteralPath $mfa
    Assert-That ($m.IsMfaRegistered -eq 'True') 'MFA field missing'
    Assert-That ($m.DisplayName -ceq "'=1+1") 'Formula-like display name must be escaped in the exported CSV'
    $inactive = Join-Path $tmp 'inactive.csv'
    & (Join-Path $root 'Users-who-have-not-logged-in-for-90-days.ps1') -OutputPath $inactive
    $i = @(Import-Csv -LiteralPath $inactive)
    Assert-That ($i.Count -eq 2) 'Recent account should be excluded'
    Assert-That (($i | Where-Object UserPrincipalName -eq 'old@example.com').Status -eq 'Inactive') 'Failed attempts must not reset successful sign-in'
    Assert-That (($i | Where-Object UserPrincipalName -eq 'unknown@example.com').Status -eq 'Unknown') 'Missing data must not be classified inactive'
    $signins = Join-Path $tmp 'signin.csv'
    $savedCulture = [Globalization.CultureInfo]::CurrentCulture
    try {
        [Globalization.CultureInfo]::CurrentCulture = [Globalization.CultureInfo]::GetCultureInfo('th-TH')
        & (Join-Path $root 'When-was-the-last-time-the-user-logged-in.ps1') -OutputPath $signins
    } finally {
        [Globalization.CultureInfo]::CurrentCulture = $savedCulture
    }
    Assert-That ((Import-Csv -LiteralPath $signins).ErrorCode -eq '0') 'Sign-in status missing'
    $blocked = $false
    try { & (Join-Path $root 'MFA-Status.ps1') -OutputPath $mfa } catch { $blocked = $_.Exception.Message -match 'already exists' }
    Assert-That $blocked 'Existing output must not be overwritten'
    # Verify the common CSV conversion used by all reports with synthetic fields.
    . (Join-Path $root 'lib/ReportCsv.ps1')
    $raw = [pscustomobject][ordered]@{
        Equals = '=1+1'
        Plus = '+1'
        Minus = '-text'
        At = '@text'
        LeadingSpace = '  =1+1'
        Tab = " `tplain"
        Newline = "`nplain"
        WideEquals = ([string][char]0xFF1D + '1+1')
        Normal = 'normal,"quoted"'
        Numeric = -2
        Flag = $true
        Missing = $null
    }
    $safe = $raw | ConvertTo-SpreadsheetSafeReportRow
    foreach ($field in @('Equals','Plus','Minus','At','LeadingSpace','Tab','Newline','WideEquals')) {
        Assert-That ($safe.$field -ceq ("'" + $raw.$field)) "Expected escaped field: $field"
    }
    Assert-That ($raw.Equals -ceq '=1+1') 'Original input must remain unchanged'
    Assert-That ($safe.Normal -ceq $raw.Normal) 'Normal text changed'
    Assert-That ($safe.Numeric -eq -2 -and $safe.Numeric -is [int]) 'Numeric value changed'
    Assert-That ($safe.Flag -is [bool] -and $safe.Flag) 'Boolean value changed'
    Assert-That ($null -eq $safe.Missing) 'Null value changed'
    $safePath = Join-Path $tmp 'safe.csv'
    Export-ReportCsv -Rows $raw -OutputPath $safePath
    $blocked = $false
    try { Export-ReportCsv -Rows $raw -OutputPath $safePath } catch { $blocked = $true }
    Assert-That $blocked 'The CSV writer must refuse an existing report'
    $roundTrip = Import-Csv -LiteralPath $safePath
    Assert-That ($roundTrip.Normal -ceq $raw.Normal) 'CSV quoting changed normal text'
    Assert-That ($roundTrip.Equals -ceq "'=1+1") 'CSV roundtrip lost the protective prefix'
    Write-Host 'PASS: synthetic Graph reporting and CSV safety behavior'
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
