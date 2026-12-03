<#
.SYNOPSIS
Closes a Windows Installer Database.

.DESCRIPTION
The Close-WindowsInstallerDatabase function releases the COM object for each Windows Installer Database
passed to it (including via the pipeline). Use -Commit to commit pending changes first (for databases opened writable).

.PARAMETER Database
Specifies the Windows Installer Database COM object(s) to release. Mandatory.

.PARAMETER Commit
Calls Commit on each database before releasing it.

.EXAMPLE
$Database = Open-WindowsInstallerDatabase -DatabasePath "C:\Path\To\Database.msi"
Close-WindowsInstallerDatabase -Database $Database

Opens a Windows Installer Database and then closes it.

.EXAMPLE
Close-WindowsInstallerDatabase -Database $Database -Commit

Commits changes to a writable database, then releases it.
#>
function Close-WindowsInstallerDatabase {
	[CmdletBinding()]
	param (
		[Parameter(Mandatory = $true, ValueFromPipeline = $true)]
		[System.__ComObject] $Database,

		[Parameter(Mandatory = $false)]
		[switch] $Commit
	)

	process {
		try {
			if ($Commit) {
				Invoke-WindowsInstallerComMember -InputObject $Database -Name 'Commit' -MemberType Method | Out-Null
			}
		} finally {
			[System.Runtime.InteropServices.Marshal]::ReleaseComObject($Database) | Out-Null
		}
	}
}
