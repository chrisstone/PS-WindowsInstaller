BeforeAll {
	Import-Module "$PSScriptRoot\..\PS-WindowsInstaller\PS-WindowsInstaller.psd1" -Force
	. "$PSScriptRoot\TestHelpers.ps1"
	$script:Dir = [string](Get-Item -LiteralPath $TestDrive).FullName
	$script:Fake = New-Object -ComObject WindowsInstaller.Installer
	$script:CodeA = '{AAAAAAAA-1111-2222-3333-444444444444}'
	$script:CodeB = '{BBBBBBBB-1111-2222-3333-444444444444}'
	$script:Missing = '{00000000-0000-0000-0000-000000000000}'
}

AfterAll {
	Remove-TestComObject $script:Fake
}

Describe 'New-WindowsInstallerInstaller' {
	It 'returns a WindowsInstaller.Installer COM object' {
		$I = New-WindowsInstallerInstaller
		try {
			$I | Should -Not -BeNullOrEmpty
			$I | Should -BeOfType [System.__ComObject]
			{ Get-TestComProperty $I 'UILevel' } | Should -Not -Throw
		} finally {
			Remove-TestComObject $I
		}
	}

	It 'returns nothing with -WhatIf' {
		New-WindowsInstallerInstaller -WhatIf | Should -BeNullOrEmpty
	}
}

Describe 'Remove-WindowsInstallerObject' {
	It 'releases the COM object' {
		$I = New-Object -ComObject WindowsInstaller.Installer
		Remove-WindowsInstallerObject -InputObject $I
		{ Get-TestComProperty $I 'UILevel' } | Should -Throw
	}

	It 'releases every piped object' {
		$Objs = @(1..2 | ForEach-Object { New-Object -ComObject WindowsInstaller.Installer })
		$Objs | Remove-WindowsInstallerObject
		foreach ($O in $Objs) {
			{ Get-TestComProperty $O 'UILevel' } | Should -Throw
		}
	}

	It 'does not release with -WhatIf' {
		$I = New-Object -ComObject WindowsInstaller.Installer
		try {
			Remove-WindowsInstallerObject -InputObject $I -WhatIf
			{ Get-TestComProperty $I 'UILevel' } | Should -Not -Throw
		} finally {
			Remove-TestComObject $I
		}
	}

	It 'warns instead of throwing when the object is already released' {
		$I = New-Object -ComObject WindowsInstaller.Installer
		Remove-TestComObject $I
		{ Remove-WindowsInstallerObject -InputObject $I -WarningAction SilentlyContinue } | Should -Not -Throw
	}
}

Describe 'Get-WindowsInstallerInstallerProduct' {
	It 'emits each product code as its own string (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { @($script:CodeA, $script:CodeB) }
		$R = @(Get-WindowsInstallerInstallerProduct -Installer $script:Fake)
		$R.Count | Should -Be 2
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'Products' -and $MemberType -eq 'GetProperty'
		}
	}

	It 'does not release a caller-supplied installer' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { @() }
		$I = New-Object -ComObject WindowsInstaller.Installer
		try {
			$null = Get-WindowsInstallerInstallerProduct -Installer $I
			{ Get-TestComProperty $I 'UILevel' } | Should -Not -Throw
		} finally {
			Remove-TestComObject $I
		}
	}

	It 'lists installed products on this machine (read-only)' {
		$R = @(Get-WindowsInstallerInstallerProduct)
		if ($R.Count -eq 0) {
			Set-ItResult -Skipped -Because 'no products are installed on this machine'
			return
		}
		$R[0] | Should -BeOfType [string]
		$R[0] | Should -Match '^\{[0-9A-Fa-f-]{36}\}$'
	}
}

Describe 'Get-WindowsInstallerInstallerProductInfo' {
	It 'returns a hashtable with the product code and requested properties (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { "value-of-$($ArgumentList[1])" }
		$R = Get-WindowsInstallerInstallerProductInfo -ProductCode $script:CodeA -Properties 'ProductName', 'Publisher' -Installer $script:Fake
		$R | Should -BeOfType [hashtable]
		$R.ProductCode | Should -Be $script:CodeA
		$R.ProductName | Should -Be 'value-of-ProductName'
		$R.Publisher | Should -Be 'value-of-Publisher'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 2 -Exactly -ParameterFilter {
			$Name -eq 'ProductInfo' -and $MemberType -eq 'GetProperty' -and $ArgumentList[0] -eq '{AAAAAAAA-1111-2222-3333-444444444444}'
		}
	}

	It 'stores $null for a property that is missing and keeps going (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember {
			if ($ArgumentList[1] -eq 'HelpLink') { throw 'unknown property' }
			'ok'
		}
		$R = Get-WindowsInstallerInstallerProductInfo -ProductCode $script:CodeA -Properties 'HelpLink', 'Publisher' -Installer $script:Fake
		$R.ContainsKey('HelpLink') | Should -BeTrue
		$R.HelpLink | Should -BeNullOrEmpty
		$R.Publisher | Should -Be 'ok'
	}

	It 'queries the default property list when none is given (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 'x' }
		$R = Get-WindowsInstallerInstallerProductInfo -ProductCode $script:CodeA -Installer $script:Fake
		$R.ContainsKey('ProductName') | Should -BeTrue
		$R.ContainsKey('VersionString') | Should -BeTrue
		$R.ContainsKey('InstallDate') | Should -BeTrue
	}

	It 'accepts piped product codes (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 'x' }
		$R = @($script:CodeA, $script:CodeB | Get-WindowsInstallerInstallerProductInfo -Properties 'ProductName' -Installer $script:Fake)
		$R.Count | Should -Be 2
		$R[1].ProductCode | Should -Be $script:CodeB
	}

	It 'rejects an invalid product code' {
		{ Get-WindowsInstallerInstallerProductInfo -ProductCode 'not-a-guid' -Installer $script:Fake } | Should -Throw
	}

	It 'returns info for an installed product (read-only, real)' {
		$Code = @(Get-WindowsInstallerInstallerProduct) | Select-Object -First 1
		if (-not $Code) {
			Set-ItResult -Skipped -Because 'no products are installed on this machine'
			return
		}
		$R = Get-WindowsInstallerInstallerProductInfo -ProductCode $Code -Properties 'ProductName', 'VersionString'
		$R.ProductCode | Should -Be $Code
		$R.ContainsKey('ProductName') | Should -BeTrue
	}
}

Describe 'Get-WindowsInstallerInstallerProductState' {
	It 'casts the COM value to MSI.MsiInstallState (mocked)' -ForEach @(
		@{ Raw = 3; Expected = 'msiInstallStateLocal' }
		@{ Raw = -1; Expected = 'msiInstallStateUnknown' }
		@{ Raw = -2; Expected = 'msiInstallStateInvalidArg' }
		@{ Raw = 2; Expected = 'msiInstallStateAbsent' }
	) {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { $Raw }
		$R = Get-WindowsInstallerInstallerProductState -ProductCode '{AAAAAAAA-1111-2222-3333-444444444444}' -Installer $script:Fake
		$R | Should -BeOfType ([type]'MSI.MsiInstallState')
		$R.ToString() | Should -Be $Expected
	}

	It 'calls ProductState with the product code (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 3 }
		$null = Get-WindowsInstallerInstallerProductState -ProductCode $script:CodeA -Installer $script:Fake
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'ProductState' -and $MemberType -eq 'GetProperty' -and $ArgumentList[0] -eq '{AAAAAAAA-1111-2222-3333-444444444444}'
		}
	}

	It 'accepts piped product codes (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 3 }
		@($script:CodeA, $script:CodeB | Get-WindowsInstallerInstallerProductState -Installer $script:Fake).Count | Should -Be 2
	}

	It 'rejects an invalid product code' {
		{ Get-WindowsInstallerInstallerProductState -ProductCode '{nope}' -Installer $script:Fake } | Should -Throw
	}

	It 'reports Unknown for a product that is not installed (real, read-only)' {
		(Get-WindowsInstallerInstallerProductState -ProductCode $script:Missing).ToString() | Should -Be 'msiInstallStateUnknown'
	}
}

Describe 'Get-WindowsInstallerInstallerRelatedProduct' {
	It 'calls RelatedProducts with the upgrade code (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { @('{CCCCCCCC-1111-2222-3333-444444444444}') }
		$R = @(Get-WindowsInstallerInstallerRelatedProduct -UpgradeCode $script:CodeA -Installer $script:Fake)
		$R | Should -Be '{CCCCCCCC-1111-2222-3333-444444444444}'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'RelatedProducts' -and $MemberType -eq 'GetProperty' -and $ArgumentList[0] -eq '{AAAAAAAA-1111-2222-3333-444444444444}'
		}
	}

	It 'rejects an invalid upgrade code' {
		{ Get-WindowsInstallerInstallerRelatedProduct -UpgradeCode 'bad' -Installer $script:Fake } | Should -Throw
	}

	It 'returns nothing for an unknown upgrade code (real, read-only)' {
		@(Get-WindowsInstallerInstallerRelatedProduct -UpgradeCode $script:Missing).Count | Should -Be 0
	}
}

Describe 'Get-WindowsInstallerInstallerUILevel' {
	It 'is exported' {
		Get-Command Get-WindowsInstallerInstallerUILevel -Module PS-WindowsInstaller | Should -Not -BeNullOrEmpty
	}

	It 'returns an MSI.MsiUILevel (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 5 }
		$R = Get-WindowsInstallerInstallerUILevel -Installer $script:Fake
		$R | Should -BeOfType ([type]'MSI.MsiUILevel')
		$R.ToString() | Should -Be 'msiUILevelFull'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'UILevel' -and $MemberType -eq 'GetProperty'
		}
	}

	It 'decodes flag combinations (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 35 }
		$R = Get-WindowsInstallerInstallerUILevel -Installer $script:Fake
		$R.ToString() | Should -Be "msiUILevelBasic, msiUILevelHideCancel"
		[int]$R | Should -Be 35
	}

	It 'accepts the installer from the pipeline (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 2 }
		($script:Fake | Get-WindowsInstallerInstallerUILevel).ToString() | Should -Be 'msiUILevelNone'
	}

	It 'reads the real default UI level without changing it' {
		Get-WindowsInstallerInstallerUILevel | Should -BeOfType ([type]'MSI.MsiUILevel')
	}
}

Describe 'Set-WindowsInstallerInstallerUILevel' {
	It 'sets UILevel via SetProperty with the integer value (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerInstallerUILevel -UILevel msiUILevelNone -Installer $script:Fake
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'UILevel' -and $MemberType -eq 'SetProperty' -and [int]$ArgumentList[0] -eq 2
		}
	}

	It 'accepts a flag combination such as "msiUILevelBasic, msiUILevelHideCancel" (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerInstallerUILevel -UILevel 'msiUILevelBasic, msiUILevelHideCancel' -Installer $script:Fake
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'UILevel' -and $MemberType -eq 'SetProperty' -and [int]$ArgumentList[0] -eq 35
		}
	}

	It 'rejects a base level above Full (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		{ Set-WindowsInstallerInstallerUILevel -UILevel ([MSI.MsiUILevel]38) -Installer $script:Fake } | Should -Throw
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}

	It 'does nothing with -WhatIf' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerInstallerUILevel -UILevel msiUILevelFull -Installer $script:Fake -WhatIf
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}
}

Describe 'Set-WindowsInstallerInstallerLog' {
	It 'accepts "*v" and passes mode and file through (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerInstallerLog -LogMode '*v' -LogFile 'C:\Temp\msi.log' -Installer $script:Fake
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'EnableLog' -and $MemberType -eq 'Method' -and $ArgumentList[0] -eq '*v' -and $ArgumentList[1] -eq 'C:\Temp\msi.log'
		}
	}

	It 'accepts an empty LogFile to turn logging off (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerInstallerLog -LogMode 'voicewarmupx' -LogFile '' -Installer $script:Fake
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'EnableLog' -and $ArgumentList[1] -eq ''
		}
	}

	It 'rejects invalid log mode <Mode>' -ForEach @(
		@{ Mode = 'z' }
		@{ Mode = '+' }
		@{ Mode = '!+' }
		@{ Mode = 'v z' }
	) {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		{ Set-WindowsInstallerInstallerLog -LogMode $Mode -LogFile '' -Installer $script:Fake } | Should -Throw
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}

	It 'does nothing with -WhatIf' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerInstallerLog -LogMode '*v' -LogFile '' -Installer $script:Fake -WhatIf
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}
}

Describe 'Install-WindowsInstallerInstallerProduct' {
	BeforeAll {
		$script:Pkg = [string](Join-Path $script:Dir 'fake.msi')
		Set-Content -LiteralPath $script:Pkg -Value 'not a real package'
		$script:Txt = [string](Join-Path $script:Dir 'fake.txt')
		Set-Content -LiteralPath $script:Txt -Value 'x'
	}

	It 'calls InstallProduct with the path and an empty command line (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Install-WindowsInstallerInstallerProduct -PackagePath $script:Pkg -Installer $script:Fake
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'InstallProduct' -and $MemberType -eq 'Method' -and $ArgumentList[0] -like '*fake.msi' -and $ArgumentList[1] -eq ''
		}
	}

	It 'joins PropertyValues with spaces (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Install-WindowsInstallerInstallerProduct -PackagePath $script:Pkg -PropertyValues 'REBOOT=ReallySuppress', 'ALLUSERS=1' -Installer $script:Fake
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'InstallProduct' -and $ArgumentList[1] -eq 'REBOOT=ReallySuppress ALLUSERS=1'
		}
	}

	It 'throws when the package does not exist' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		{ Install-WindowsInstallerInstallerProduct -PackagePath (Join-Path $script:Dir 'missing.msi') -Installer $script:Fake } | Should -Throw '*not found*'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}

	It 'throws when the file is not an .msi' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		{ Install-WindowsInstallerInstallerProduct -PackagePath $script:Txt -Installer $script:Fake } | Should -Throw '*.msi*'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}

	It 'does not install with -WhatIf' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Install-WindowsInstallerInstallerProduct -PackagePath $script:Pkg -Installer $script:Fake -WhatIf
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}
}

Describe 'Repair-WindowsInstallerInstallerProduct' {
	It 'is invokable (regression: it used to fail on a bogus attribute)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		{ Repair-WindowsInstallerInstallerProduct -ProductCode $script:CodeA -Installer $script:Fake } | Should -Not -Throw
	}

	It 'defaults to FileOlderVersion|MachineData|UserData|Shortcut (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Repair-WindowsInstallerInstallerProduct -ProductCode $script:CodeA -Installer $script:Fake
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'ReinstallProduct' -and $MemberType -eq 'Method' -and
			$ArgumentList[0] -eq '{AAAAAAAA-1111-2222-3333-444444444444}' -and [int]$ArgumentList[1] -eq (4 + 128 + 256 + 512)
		}
	}

	It 'honours an explicit ReinstallMode combination (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Repair-WindowsInstallerInstallerProduct -ProductCode $script:CodeA -Installer $script:Fake -ReinstallMode 'msiReinstallModeFileMissing, msiReinstallModePackage'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'ReinstallProduct' -and [int]$ArgumentList[1] -eq (2 + 1024)
		}
	}

	It 'repairs each piped product code (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		$script:CodeA, $script:CodeB | Repair-WindowsInstallerInstallerProduct -Installer $script:Fake
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 2 -Exactly -ParameterFilter { $Name -eq 'ReinstallProduct' }
	}

	It 'does nothing with -WhatIf' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Repair-WindowsInstallerInstallerProduct -ProductCode $script:CodeA -Installer $script:Fake -WhatIf
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}

	It 'rejects an invalid product code' {
		{ Repair-WindowsInstallerInstallerProduct -ProductCode 'bad' -Installer $script:Fake -WhatIf } | Should -Throw
	}

	It 'is reachable through the legacy Reinstall alias (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Reinstall-WindowsInstallerInstallerProduct -ProductCode $script:CodeA -Installer $script:Fake
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter { $Name -eq 'ReinstallProduct' }
	}
}

Describe 'Set-WindowsInstallerInstallerProduct' {
	It 'calls ConfigureProduct with code, level and state (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerInstallerProduct -ProductCode $script:CodeA -InstallState msiInstallStateLocal -InstallLevel 7 -Installer $script:Fake
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'ConfigureProduct' -and $MemberType -eq 'Method' -and $ArgumentList[0] -eq '{AAAAAAAA-1111-2222-3333-444444444444}' -and
			[int]$ArgumentList[1] -eq 7 -and [int]$ArgumentList[2] -eq 3
		}
	}

	It 'defaults InstallLevel to 0 (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerInstallerProduct -ProductCode $script:CodeA -InstallState msiInstallStateDefault -Installer $script:Fake
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'ConfigureProduct' -and [int]$ArgumentList[1] -eq 0 -and [int]$ArgumentList[2] -eq 5
		}
	}

	It 'rejects an InstallState outside 1-5 (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		{ Set-WindowsInstallerInstallerProduct -ProductCode $script:CodeA -InstallState msiInstallStateUnknown -Installer $script:Fake } | Should -Throw
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}

	It 'rejects an InstallLevel above 65535' {
		{ Set-WindowsInstallerInstallerProduct -ProductCode $script:CodeA -InstallState msiInstallStateLocal -InstallLevel 65536 -Installer $script:Fake } | Should -Throw
	}

	It 'does nothing with -WhatIf' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerInstallerProduct -ProductCode $script:CodeA -InstallState msiInstallStateLocal -Installer $script:Fake -WhatIf
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}
}

Describe 'Open-WindowsInstallerPackage' {
	BeforeAll {
		$script:Pkg = [string](Join-Path $script:Dir 'open-package.msi')
		New-TestMsi -Path $script:Pkg
	}

	It 'calls OpenPackage with the path (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 'session' }
		$R = Open-WindowsInstallerPackage -PackagePath $script:Pkg -Installer $script:Fake
		$R | Should -Be 'session'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'OpenPackage' -and $MemberType -eq 'Method' -and $ArgumentList[0] -like '*open-package.msi'
		}
	}

	It 'throws for a missing package' {
		{ Open-WindowsInstallerPackage -PackagePath (Join-Path $script:Dir 'missing.msi') -Installer $script:Fake } | Should -Throw '*not found*'
	}
}

Describe 'Open-WindowsInstallerProduct' {
	It 'calls OpenProduct with the product code (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 'session' }
		Open-WindowsInstallerProduct -ProductCode $script:CodeA -Installer $script:Fake | Should -Be 'session'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'OpenProduct' -and $MemberType -eq 'Method' -and $ArgumentList[0] -eq '{AAAAAAAA-1111-2222-3333-444444444444}'
		}
	}

	It 'rejects an invalid product code' {
		{ Open-WindowsInstallerProduct -ProductCode 'bad' -Installer $script:Fake } | Should -Throw
	}
}
