BeforeAll {
	Import-Module "$PSScriptRoot\..\PS-WindowsInstaller\PS-WindowsInstaller.psd1" -Force
	. "$PSScriptRoot\TestHelpers.ps1"
	$script:Dir = [string](Get-Item -LiteralPath $TestDrive).FullName
}

Describe 'Open-WindowsInstallerDatabase' {
	BeforeAll {
		$script:Msi = [string](Join-Path $script:Dir 'open.msi')
		New-TestMsi -Path $script:Msi
		$script:Installer = New-Object -ComObject WindowsInstaller.Installer
	}

	AfterAll {
		Remove-TestComObject $script:Installer
		Invoke-TestGC
	}

	It 'opens read-only by default' {
		$Db = Open-WindowsInstallerDatabase -DatabasePath $script:Msi -Installer $script:Installer
		try {
			$Db | Should -Not -BeNullOrEmpty
			(Get-TestComProperty $Db 'DatabaseState') | Should -Be 0
		} finally {
			Close-WindowsInstallerDatabase -Database $Db
		}
	}

	It 'works when no Installer is supplied (creates and releases its own)' {
		$Db = Open-WindowsInstallerDatabase -DatabasePath $script:Msi
		try {
			$Db | Should -Not -BeNullOrEmpty
		} finally {
			Close-WindowsInstallerDatabase -Database $Db
		}
	}

	It 'accepts the path from the pipeline' {
		$Db = $script:Msi | Open-WindowsInstallerDatabase -Installer $script:Installer
		try {
			$Db | Should -Not -BeNullOrEmpty
		} finally {
			Close-WindowsInstallerDatabase -Database $Db
		}
	}

	It 'opens in Transact mode when asked' {
		$Db = Open-WindowsInstallerDatabase -DatabasePath $script:Msi -Installer $script:Installer -OpenMode msiOpenDatabaseModeTransact
		try {
			(Get-TestComProperty $Db 'DatabaseState') | Should -Be 1
		} finally {
			Close-WindowsInstallerDatabase -Database $Db
		}
	}

	It 'passes the OpenMode integer to the COM call' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { $null }
		Open-WindowsInstallerDatabase -DatabasePath $script:Msi -Installer $script:Installer -OpenMode msiOpenDatabaseModeDirect
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'OpenDatabase' -and $MemberType -eq 'Method' -and [int]$ArgumentList[1] -eq 2 -and $ArgumentList[0] -like '*open.msi'
		}
	}

	It 'defaults to read-only (0) on the COM call' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { $null }
		Open-WindowsInstallerDatabase -DatabasePath $script:Msi -Installer $script:Installer
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'OpenDatabase' -and [int]$ArgumentList[1] -eq 0
		}
	}

	It 'throws for a missing file in a non-create mode' {
		$Missing = [string](Join-Path $script:Dir 'missing.msi')
		{ Open-WindowsInstallerDatabase -DatabasePath $Missing -Installer $script:Installer } | Should -Throw '*not found*'
	}

	It 'does not require the file to exist in Create mode' {
		$New = [string](Join-Path $script:Dir 'created.msi')
		$Db = Open-WindowsInstallerDatabase -DatabasePath $New -Installer $script:Installer -OpenMode msiOpenDatabaseModeCreate
		try {
			$Db | Should -Not -BeNullOrEmpty
		} finally {
			Close-WindowsInstallerDatabase -Database $Db
			Invoke-TestGC
		}
	}

	It 'resolves a relative path against $PWD, not the process working directory' {
		# Process cwd stays where it is; only the PowerShell location moves to the fixture dir.
		Push-Location -LiteralPath $script:Dir
		try {
			[Environment]::CurrentDirectory | Should -Not -Be $script:Dir
			$Db = Open-WindowsInstallerDatabase -DatabasePath '.\open.msi' -Installer $script:Installer
			$Db | Should -Not -BeNullOrEmpty
			Close-WindowsInstallerDatabase -Database $Db
		} finally {
			Pop-Location
		}
	}

	It 'passes a full path to COM for a relative path' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { $null }
		Push-Location -LiteralPath $script:Dir
		try {
			Open-WindowsInstallerDatabase -DatabasePath '.\open.msi' -Installer $script:Installer
		} finally {
			Pop-Location
		}
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			[System.IO.Path]::IsPathRooted($ArgumentList[0]) -and $ArgumentList[0] -eq $script:Msi
		}
	}

	It 'rejects an undefined OpenMode' {
		{ Open-WindowsInstallerDatabase -DatabasePath $script:Msi -Installer $script:Installer -OpenMode 'bogus' } | Should -Throw
	}
}

Describe 'Close-WindowsInstallerDatabase' {
	BeforeAll {
		$script:Msi = [string](Join-Path $script:Dir 'close.msi')
		New-TestMsi -Path $script:Msi
		$script:Installer = New-Object -ComObject WindowsInstaller.Installer
	}

	AfterAll {
		Remove-TestComObject $script:Installer
		Invoke-TestGC
	}

	It 'releases the database COM object' {
		$Db = $script:Installer.OpenDatabase($script:Msi, 0)
		Close-WindowsInstallerDatabase -Database $Db
		{ Get-TestComProperty $Db 'DatabaseState' } | Should -Throw
	}

	It 'releases every database that is piped in' {
		$Dbs = @(1..3 | ForEach-Object { $script:Installer.OpenDatabase($script:Msi, 0) })
		$Dbs | Close-WindowsInstallerDatabase
		foreach ($Db in $Dbs) {
			{ Get-TestComProperty $Db 'DatabaseState' } | Should -Throw
		}
	}

	It 'does not commit unless -Commit is given' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		$Dummy = New-Object -ComObject WindowsInstaller.Installer
		Close-WindowsInstallerDatabase -Database $Dummy
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}

	It 'commits each database before releasing it with -Commit' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		$Dummies = @(1..2 | ForEach-Object { New-Object -ComObject WindowsInstaller.Installer })
		$Dummies | Close-WindowsInstallerDatabase -Commit
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 2 -Exactly -ParameterFilter {
			$Name -eq 'Commit' -and $MemberType -eq 'Method'
		}
	}

	It 'still releases the database when Commit throws' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { throw 'commit failed' }
		$Dummy = New-Object -ComObject WindowsInstaller.Installer
		{ Close-WindowsInstallerDatabase -Database $Dummy -Commit } | Should -Throw '*commit failed*'
		{ Get-TestComProperty $Dummy 'UILevel' } | Should -Throw
	}
}

Describe 'Get-WindowsInstallerDatabaseTable' {
	BeforeAll {
		$script:Msi = [string](Join-Path $script:Dir 'table.msi')
		New-TestMsi -Path $script:Msi
		$script:Installer = New-Object -ComObject WindowsInstaller.Installer
		$script:Db = $script:Installer.OpenDatabase($script:Msi, 0)
	}

	AfterAll {
		Remove-TestComObject $script:Db
		Remove-TestComObject $script:Installer
		Invoke-TestGC
	}

	It 'reads a table outside any well-known schema, discovering its columns' {
		$Rows = @(Get-WindowsInstallerDatabaseTable -Database $script:Db -TableName 'Foo_Bar')
		$Rows.Count | Should -Be 2
		$Rows[0] | Should -BeOfType [hashtable]
		@($Rows[0].Keys | Sort-Object) | Should -Be @('A', 'B', 'C')
		($Rows | Where-Object { $_.A -eq 'a1' }).B | Should -Be 'b1'
		($Rows | Where-Object { $_.A -eq 'a2' }).C | Should -Be 'c2'
	}

	It 'reads the Property table as rows' {
		$Rows = @(Get-WindowsInstallerDatabaseTable -Database $script:Db -TableName 'Property')
		$Rows.Count | Should -Be 2
		($Rows | Where-Object { $_.Property -eq 'ProductName' }).Value | Should -Be 'Fixture Product'
	}

	It 'filters with -Where' {
		$Rows = @(Get-WindowsInstallerDatabaseTable -Database $script:Db -TableName 'Foo_Bar' -Where "``A``='a2'")
		$Rows.Count | Should -Be 1
		$Rows[0].C | Should -Be 'c2'
	}

	It 'returns nothing when -Where matches no rows' {
		@(Get-WindowsInstallerDatabaseTable -Database $script:Db -TableName 'Foo_Bar' -Where "``A``='nope'").Count | Should -Be 0
	}

	It 'maps column 1 to column 2 with -AsHashtable' {
		$Map = Get-WindowsInstallerDatabaseTable -Database $script:Db -TableName 'Property' -AsHashtable
		$Map | Should -BeOfType [hashtable]
		$Map['ProductName'] | Should -Be 'Fixture Product'
		$Map['ProductCode'] | Should -Be '{11111111-2222-3333-4444-555555555555}'
	}

	It 'combines -AsHashtable with -Where' {
		$Map = Get-WindowsInstallerDatabaseTable -Database $script:Db -TableName 'Property' -AsHashtable -Where "``Property``='ProductCode'"
		$Map.Count | Should -Be 1
		$Map['ProductCode'] | Should -Be '{11111111-2222-3333-4444-555555555555}'
	}

	It 'throws for -AsHashtable on a single-column table' {
		{ Get-WindowsInstallerDatabaseTable -Database $script:Db -TableName 'One' -AsHashtable } | Should -Throw '*fewer than 2 columns*'
	}

	It 'still reads a single-column table as rows' {
		$Rows = @(Get-WindowsInstallerDatabaseTable -Database $script:Db -TableName 'One')
		$Rows.Count | Should -Be 1
		$Rows[0].A | Should -Be 'only'
	}

	It 'throws for a table that does not exist' {
		{ Get-WindowsInstallerDatabaseTable -Database $script:Db -TableName 'NoSuchTable' } | Should -Throw
	}

	It 'rejects unsafe table names: <Name>' -ForEach @(
		@{ Name = 'semicolon'; Table = 'Foo;DROP' }
		@{ Name = 'backtick'; Table = 'Foo`Bar' }
		@{ Name = 'space'; Table = 'Foo Bar' }
		@{ Name = 'leading digit'; Table = '1Foo' }
		@{ Name = 'quote'; Table = "Foo'" }
	) {
		{ Get-WindowsInstallerDatabaseTable -Database $script:Db -TableName $Table } | Should -Throw
	}

	It 'leaves the database usable after a call (view is closed, not the database)' {
		$null = Get-WindowsInstallerDatabaseTable -Database $script:Db -TableName 'Foo_Bar'
		@(Get-WindowsInstallerDatabaseTable -Database $script:Db -TableName 'Foo_Bar').Count | Should -Be 2
	}
}

Describe 'Writable database round-trip' {
	BeforeAll {
		$script:Msi = [string](Join-Path $script:Dir 'roundtrip.msi')
		New-TestMsi -Path $script:Msi
	}

	AfterAll {
		Invoke-TestGC
	}

	It 'persists a row written in Transact mode after Close -Commit' {
		$Db = Open-WindowsInstallerDatabase -DatabasePath $script:Msi -OpenMode msiOpenDatabaseModeTransact
		try {
			Invoke-TestDatabaseSql -Database $Db -Sql "INSERT INTO ``Foo_Bar`` (``A``, ``B``, ``C``) VALUES ('a3', 'b3', 'c3')"
		} finally {
			Close-WindowsInstallerDatabase -Database $Db -Commit
		}
		Invoke-TestGC

		$Db = Open-WindowsInstallerDatabase -DatabasePath $script:Msi
		try {
			$Rows = @(Get-WindowsInstallerDatabaseTable -Database $Db -TableName 'Foo_Bar' -Where "``A``='a3'")
			$Rows.Count | Should -Be 1
			$Rows[0].B | Should -Be 'b3'
		} finally {
			Close-WindowsInstallerDatabase -Database $Db
			Invoke-TestGC
		}
	}

	It 'discards a Transact write that is closed without -Commit' {
		$Db = Open-WindowsInstallerDatabase -DatabasePath $script:Msi -OpenMode msiOpenDatabaseModeTransact
		try {
			Invoke-TestDatabaseSql -Database $Db -Sql "INSERT INTO ``Foo_Bar`` (``A``, ``B``, ``C``) VALUES ('a4', 'b4', 'c4')"
		} finally {
			Close-WindowsInstallerDatabase -Database $Db
		}
		Invoke-TestGC

		$Db = Open-WindowsInstallerDatabase -DatabasePath $script:Msi
		try {
			@(Get-WindowsInstallerDatabaseTable -Database $Db -TableName 'Foo_Bar' -Where "``A``='a4'").Count | Should -Be 0
		} finally {
			Close-WindowsInstallerDatabase -Database $Db
			Invoke-TestGC
		}
	}
}
