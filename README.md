# ExportManagerHierarchy

PowerShell script that exports every employee reporting to a given manager
from Active Directory — direct **and** indirect reports — to a timestamped
CSV file.

## What it does

- Prompts for a manager by **email address, UPN, or SAM account name**
- Recursively walks the `manager` attribute in AD to build the full
  reporting hierarchy beneath that person
- Writes results to `ManagerHierarchy_yyyyMMdd_HHmmss.csv` in the script's
  directory and prints a summary table to the console

## Output columns

| Column | Description |
|---|---|
| Level | Org depth (1 = direct report of the manager) |
| Name | Display name |
| SamAccountName | Login name |
| Title | Job title |
| Department | Department |
| EmailAddress | Email address |
| ReportsTo | Name of the person this employee reports to |

## Requirements

- Windows with the **ActiveDirectory** PowerShell module
  (part of RSAT: `Add-WindowsCapability -Online -Name Rsat.ActiveDirectory.DS-LDS.Tools~~~~0.0.1.0`)
- An account with read access to user objects in the domain

## Usage

```powershell
.\ExportManagerHierarchy.ps1
# Enter Manager Email Address, UPN, or SAM Account Name: jsmith@yourdomain.local
```

Optional parameters:

```powershell
.\ExportManagerHierarchy.ps1 -DomainController dc01.yourdomain.local
.\ExportManagerHierarchy.ps1 -MaxDepth 5
```

| Parameter | Default | Purpose |
|---|---|---|
| `-DomainController` | *(empty — default DC)* | Target a specific domain controller |
| `-MaxDepth` | `10` | Cap on how deep the org walk descends |

## Safety features

- **Cycle detection** — if the AD `manager` chain ever loops, the branch is
  skipped with a warning instead of recursing forever
- **Depth cap** (`-MaxDepth`) — bounds the walk in very large hierarchies
- Resolves the manager by mail, UPN, or SAM account name and takes the
  first match if several objects share the value

## Notes

Written for IT administration workflows — e.g., auditing a department's
membership, planning communications, or preparing access reviews.
Read-only: the script never modifies directory objects.

## License

[MIT](LICENSE)
