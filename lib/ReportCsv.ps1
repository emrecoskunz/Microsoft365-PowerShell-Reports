# Keep potentially executable spreadsheet text inert on initial CSV import.
# This is defense in depth, not a guarantee for all spreadsheet applications.
function ConvertTo-SpreadsheetSafeReportRow {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [psobject]$InputObject
    )
    process {
        $row = [ordered]@{}
        foreach ($property in $InputObject.PSObject.Properties) {
            $value = $property.Value
            if ($value -is [string] -and (
                $value -match '^[\s\u0000-\u001F\uFEFF\u200B]*[=+\-@\uFF1D\uFF0B\uFF0D\uFF20]' -or
                $value -match '^[\s\u0000-\u001F\uFEFF\u200B]*[\t\r\n]'
            )) {
                $value = "'" + $value
            }
            $row[$property.Name] = $value
        }
        [pscustomobject]$row
    }
}

function Export-ReportCsv {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [psobject[]]$Rows,
        [Parameter(Mandatory)]
        [string]$OutputPath
    )

    $options = @{
        LiteralPath = $OutputPath
        Encoding = 'UTF8'
        NoClobber = $true
    }
    # Windows PowerShell emits a #TYPE line by default. PowerShell 6+ omits it.
    if ($PSVersionTable.PSVersion.Major -lt 6) {
        $options.NoTypeInformation = $true
    }
    $Rows | ConvertTo-SpreadsheetSafeReportRow | Export-Csv @options
}
