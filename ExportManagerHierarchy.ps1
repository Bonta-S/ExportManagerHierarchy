
<#
.SYNOPSIS
    Exports all employees reporting to a specified manager from Active Directory.

.DESCRIPTION
    Prompts for a manager's username or email address, locates the user
    in Active Directory, and recursively discovers all direct and indirect
    reports beneath that manager.

    Results are exported to a timestamped CSV file located in the same
    directory as the script.

.VERSION
    1.3.0

.NOTES
    Author:        Sean Bonta
    Script Name:   ExportManagerHierarchy.ps1
    Created:       2026-07-10

    Requirements:
        - ActiveDirectory PowerShell Module
        - Access to fsdc4.fs.uml.edu
#>


Import-Module ActiveDirectory

# Configuration
$DomainController = 'fsdc4.fs.uml.edu'

# Prompt for manager
$ManagerInput = Read-Host "Enter Manager Email Address or SAM Account Name"

# Output File
$CsvPath = Join-Path `
    $PSScriptRoot `
    ("ManagerHierarchy_{0}.csv" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))

function Get-EmployeeHierarchy {
    param(
        [string]$ManagerDN,
        [int]$Level = 1,
        [string]$ReportsTo
    )

    $Manager = Get-ADUser `
        -Identity $ManagerDN `
        -Server $DomainController `
        -Properties DirectReports

    foreach ($DirectReportDN in $Manager.DirectReports) {

        $Employee = Get-ADUser `
            -Identity $DirectReportDN `
            -Server $DomainController `
            -Properties `
                Name,
                Title,
                Department,
                EmailAddress,
                SamAccountName,
                DistinguishedName

        [PSCustomObject]@{
            Level          = $Level
            Name           = $Employee.Name
            SamAccountName = $Employee.SamAccountName
            Title          = $Employee.Title
            Department     = $Employee.Department
            EmailAddress   = $Employee.EmailAddress
            ReportsTo      = $ReportsTo
        }

        Get-EmployeeHierarchy `
            -ManagerDN $Employee.DistinguishedName `
            -Level ($Level + 1) `
            -ReportsTo $Employee.Name
    }
}

try {

    #
    # Find manager by either Email, UPN, or SamAccountName
    #
    $Manager = Get-ADUser `
        -Filter {
            Mail -eq $ManagerInput -or
            UserPrincipalName -eq $ManagerInput -or
            SamAccountName -eq $ManagerInput
        } `
        -Server $DomainController `
        -Properties `
            Name,
            Mail,
            UserPrincipalName,
            DistinguishedName,
            DirectReports

    if (-not $Manager) {
        throw "Manager not found."
    }

    Write-Host ""
    Write-Host "Manager Found: $($Manager.Name)" -ForegroundColor Green
    Write-Host "Collecting hierarchy..." -ForegroundColor Yellow
    Write-Host ""

    $Results = Get-EmployeeHierarchy `
        -ManagerDN $Manager.DistinguishedName `
        -ReportsTo $Manager.Name

    if ($Results) {

        $Results |
            Sort-Object Level, Name |
            Export-Csv `
                -Path $CsvPath `
                -NoTypeInformation `
                -Encoding UTF8

        Write-Host ""
        Write-Host "Export Complete" -ForegroundColor Green
        Write-Host "Employees Found: $($Results.Count)"
        Write-Host "CSV File: $CsvPath"
        Write-Host ""

        $Results |
            Format-Table `
                Level,
                Name,
                ReportsTo,
                Title -AutoSize
    }
    else {
        Write-Host "No reports found." -ForegroundColor Yellow
    }
}
catch {
    Write-Error $_.Exception.Message
}