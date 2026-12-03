# Shared helpers for the Pester suite. Dot-source from BeforeAll; not named *.Tests.ps1 so Pester does not run it as a test file.

function Remove-TestComObject {
	param ($ComObject)
	if ($null -ne $ComObject) {
		try { [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($ComObject) } catch { Write-Verbose "Release failed: $_" }
	}
}

function Invoke-TestGC {
	[GC]::Collect()
	[GC]::WaitForPendingFinalizers()
	[GC]::Collect()
}

function Invoke-TestDatabaseSql {
	param ($Database, [string] $Sql)
	$View = $Database.OpenView([string]$Sql)
	try {
		$View.Execute()
		$View.Close()
	} finally {
		Remove-TestComObject $View
	}
}

function New-TestMsi {
	<#
	Builds a small fixture MSI at $Path with:
	  Property (Property, Value)  -> ProductCode, ProductName
	  Foo_Bar  (A, B, C)          -> a1/b1/c1, a2/b2/c2   (not part of any well-known schema)
	  One      (A)                -> single-column table
	#>
	param ([Parameter(Mandatory = $true)] [string] $Path)

	$Path = [string]$Path
	$Installer = New-Object -ComObject WindowsInstaller.Installer
	$Database = $null
	try {
		$Database = $Installer.OpenDatabase($Path, 3)
		$Statements = @(
			'CREATE TABLE `Property` (`Property` CHAR(72) NOT NULL, `Value` CHAR(255) PRIMARY KEY `Property`)'
			'CREATE TABLE `Foo_Bar` (`A` CHAR(32) NOT NULL, `B` CHAR(32), `C` CHAR(32) PRIMARY KEY `A`)'
			'CREATE TABLE `One` (`A` CHAR(32) NOT NULL PRIMARY KEY `A`)'
			"INSERT INTO ``Property`` (``Property``, ``Value``) VALUES ('ProductCode', '{11111111-2222-3333-4444-555555555555}')"
			"INSERT INTO ``Property`` (``Property``, ``Value``) VALUES ('ProductName', 'Fixture Product')"
			"INSERT INTO ``Foo_Bar`` (``A``, ``B``, ``C``) VALUES ('a1', 'b1', 'c1')"
			"INSERT INTO ``Foo_Bar`` (``A``, ``B``, ``C``) VALUES ('a2', 'b2', 'c2')"
			"INSERT INTO ``One`` (``A``) VALUES ('only')"
		)
		foreach ($Sql in $Statements) {
			Invoke-TestDatabaseSql -Database $Database -Sql $Sql
		}
		$Database.Commit()
	} finally {
		Remove-TestComObject $Database
		Remove-TestComObject $Installer
		$Database = $null
		$Installer = $null
		Invoke-TestGC
	}
}

function Get-TestComProperty {
	# Late-bound property read; throws if the RCW has been released (the PowerShell adapter can swallow that).
	param ($ComObject, [string] $Name)
	$ComObject.GetType().InvokeMember($Name, [System.Reflection.BindingFlags]::GetProperty, $null, $ComObject, @())
}
