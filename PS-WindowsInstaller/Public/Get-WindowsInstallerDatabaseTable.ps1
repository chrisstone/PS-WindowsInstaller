<#
.SYNOPSIS
Fetches a table from a Windows Installer Database.

.DESCRIPTION
The Get-WindowsInstallerDatabaseTable function retrieves data from a specified table in a Windows Installer Database.
Column names are discovered from the table itself, so any table can be read. Rows are returned as hashtables
(column name -> string value), or the whole table can be returned as a single hashtable mapping the first column
to the second.

.PARAMETER Database
Specifies the Windows Installer Database COM object from which the table is retrieved.

.PARAMETER TableName
Specifies the name of the table to retrieve. Letters, digits, underscore and period only; it is quoted in the query.

.PARAMETER AsHashtable
Returns a single hashtable mapping column 1 to column 2 (e.g. the Property table). Throws if the table has fewer than 2 columns.

.PARAMETER Where
A raw MSI SQL condition appended as WHERE <expression>, e.g. "`Property`='ProductCode'". It is not escaped or validated; do not pass untrusted input.

.EXAMPLE
$Database = Open-WindowsInstallerDatabase -DatabasePath "C:\Path\To\Database.msi"
Get-WindowsInstallerDatabaseTable -Database $Database -TableName "Property"

Retrieves the Property table as an array of hashtables.

.EXAMPLE
Get-WindowsInstallerDatabaseTable -Database $Database -TableName Property -AsHashtable -Where "`Property`='ProductCode'"

Returns @{ ProductCode = '{...}' }.

.NOTES
The former -Schema parameter was removed; columns are now read from the view's column info.
#>
function Get-WindowsInstallerDatabaseTable {
	[CmdletBinding()]
	[OutputType([System.Collections.Hashtable])]
	param (
		[Parameter(Mandatory = $true)]
		[System.__ComObject]	$Database,

		[Parameter(Mandatory = $true)]
		[ValidatePattern('^[A-Za-z_][A-Za-z0-9_.]*$')]
		[string]				$TableName,

		[Parameter(Mandatory = $false)]
		[switch]				$AsHashtable,

		[Parameter(Mandatory = $false)]
		[string]				$Where
	)

	$Query = 'SELECT * FROM `' + $TableName + '`'
	if (-not [string]::IsNullOrWhiteSpace($Where)) {
		$Query += " WHERE $Where"
	}

	$View = $null
	$Rows = [System.Collections.Generic.List[hashtable]]::new()
	$Map = @{}
	try {
		$View = Invoke-WindowsInstallerComMember -InputObject $Database -Name 'OpenView' -MemberType Method -ArgumentList @($Query)
		Invoke-WindowsInstallerComMember -InputObject $View -Name 'Execute' -MemberType Method | Out-Null

		$Names = [System.Collections.Generic.List[string]]::new()
		$Info = Invoke-WindowsInstallerComMember -InputObject $View -Name 'ColumnInfo' -MemberType GetProperty -ArgumentList @(0)
		try {
			$Count = [int](Invoke-WindowsInstallerComMember -InputObject $Info -Name 'FieldCount' -MemberType GetProperty)
			for ($i = 1; $i -le $Count; $i++) {
				$Names.Add([string](Invoke-WindowsInstallerComMember -InputObject $Info -Name 'StringData' -MemberType GetProperty -ArgumentList @($i)))
			}
		} finally {
			[System.Runtime.InteropServices.Marshal]::ReleaseComObject($Info) | Out-Null
		}

		if ($AsHashtable -and $Names.Count -lt 2) {
			throw "Table '$TableName' has fewer than 2 columns; -AsHashtable requires at least 2."
		}

		while ($null -ne ($Row = Invoke-WindowsInstallerComMember -InputObject $View -Name 'Fetch' -MemberType Method)) {
			try {
				if ($AsHashtable) {
					$Key = [string](Invoke-WindowsInstallerComMember -InputObject $Row -Name 'StringData' -MemberType GetProperty -ArgumentList @(1))
					$Map[$Key] = [string](Invoke-WindowsInstallerComMember -InputObject $Row -Name 'StringData' -MemberType GetProperty -ArgumentList @(2))
				} else {
					$RowData = @{}
					for ($i = 1; $i -le $Names.Count; $i++) {
						$RowData[$Names[$i - 1]] = Invoke-WindowsInstallerComMember -InputObject $Row -Name 'StringData' -MemberType GetProperty -ArgumentList @($i)
					}
					$Rows.Add($RowData)
				}
			} finally {
				[System.Runtime.InteropServices.Marshal]::ReleaseComObject($Row) | Out-Null
			}
		}
	} finally {
		if ($null -ne $View) {
			try { Invoke-WindowsInstallerComMember -InputObject $View -Name 'Close' -MemberType Method | Out-Null } catch { Write-Verbose "View close failed: $_" }
			[System.Runtime.InteropServices.Marshal]::ReleaseComObject($View) | Out-Null
		}
	}

	if ($AsHashtable) {
		return $Map
	}
	$Rows.ToArray()
}
