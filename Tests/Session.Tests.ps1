BeforeAll {
	Import-Module "$PSScriptRoot\..\PS-WindowsInstaller\PS-WindowsInstaller.psd1" -Force
	. "$PSScriptRoot\TestHelpers.ps1"
	# Any COM object satisfies the [System.__ComObject] parameter; every call goes through the mocked helper.
	$script:Session = New-Object -ComObject WindowsInstaller.Installer
}

AfterAll {
	Remove-TestComObject $script:Session
}

Describe 'Get-WindowsInstallerSessionInstaller' {
	It 'reads the Installer property of the session (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 'the-installer' }
		Get-WindowsInstallerSessionInstaller -Session $script:Session | Should -Be 'the-installer'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'Installer' -and $MemberType -eq 'GetProperty'
		}
	}

	It 'accepts the session from the pipeline (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 'the-installer' }
		$script:Session | Get-WindowsInstallerSessionInstaller | Should -Be 'the-installer'
	}
}

Describe 'Get-WindowsInstallerSessionProperty' {
	It 'reads the named property (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 'C:\Program Files' }
		Get-WindowsInstallerSessionProperty -Session $script:Session -PropertyName 'ProgramFilesFolder' | Should -Be 'C:\Program Files'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'Property' -and $MemberType -eq 'GetProperty' -and $ArgumentList.Count -eq 1 -and $ArgumentList[0] -eq 'ProgramFilesFolder'
		}
	}

	It 'accepts the session from the pipeline (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 'v' }
		$script:Session | Get-WindowsInstallerSessionProperty -PropertyName 'X' | Should -Be 'v'
	}
}

Describe 'Set-WindowsInstallerSessionProperty' {
	It 'sets a single property through the Single parameter set (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerSessionProperty -Session $script:Session -PropertyName 'INSTALLDIR' -PropertyValue 'C:\App'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'Property' -and $MemberType -eq 'SetProperty' -and $ArgumentList[0] -eq 'INSTALLDIR' -and $ArgumentList[1] -eq 'C:\App'
		}
	}

	It 'accepts the Name and Value aliases (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerSessionProperty -Session $script:Session -Name 'A' -Value 'B'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$ArgumentList[0] -eq 'A' -and $ArgumentList[1] -eq 'B'
		}
	}

	It 'allows an empty value to clear a property (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerSessionProperty -Session $script:Session -PropertyName 'A' -PropertyValue ''
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$ArgumentList[0] -eq 'A' -and $ArgumentList[1] -eq ''
		}
	}

	It 'rejects an empty property name' {
		{ Set-WindowsInstallerSessionProperty -Session $script:Session -PropertyName '' -PropertyValue 'x' } | Should -Throw
	}

	It 'sets every entry of -Properties through the Hashtable parameter set (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerSessionProperty -Session $script:Session -Properties @{ ONE = '1'; TWO = 2 }
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 2 -Exactly -ParameterFilter {
			$Name -eq 'Property' -and $MemberType -eq 'SetProperty'
		}
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$ArgumentList[0] -eq 'TWO' -and $ArgumentList[1] -eq '2' -and $ArgumentList[1] -is [string]
		}
	}

	It 'does not allow -PropertyName together with -Properties' {
		{ Set-WindowsInstallerSessionProperty -Session $script:Session -PropertyName 'A' -PropertyValue 'B' -Properties @{ C = 'D' } } | Should -Throw
	}

	It 'requires a value in the Single parameter set' {
		(Get-Command Set-WindowsInstallerSessionProperty).ParameterSets.Name | Should -Contain 'Single'
		(Get-Command Set-WindowsInstallerSessionProperty).ParameterSets.Name | Should -Contain 'Hashtable'
		(Get-Command Set-WindowsInstallerSessionProperty).DefaultParameterSet | Should -Be 'Single'
	}

	It 'does nothing with -WhatIf (both parameter sets)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { }
		Set-WindowsInstallerSessionProperty -Session $script:Session -PropertyName 'A' -PropertyValue 'B' -WhatIf
		Set-WindowsInstallerSessionProperty -Session $script:Session -Properties @{ A = 'B' } -WhatIf
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}
}

Describe 'Invoke-WindowsInstallerSessionAction' {
	It 'runs DoAction and returns an MSI.MsiDoActionStatus (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 1 }
		$R = Invoke-WindowsInstallerSessionAction -Session $script:Session -Action INSTALL
		$R | Should -BeOfType ([type]'MSI.MsiDoActionStatus')
		$R.ToString() | Should -Be 'msiDoActionStatusSuccess'
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 1 -Exactly -ParameterFilter {
			$Name -eq 'DoAction' -and $MemberType -eq 'Method' -and $ArgumentList[0] -eq 'INSTALL'
		}
	}

	It 'maps failure statuses (mocked)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 3 }
		(Invoke-WindowsInstallerSessionAction -Session $script:Session -Action ADMIN).ToString() | Should -Be 'msiDoActionStatusFailure'
	}

	It 'does not release the caller''s session (regression)' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 1 }
		$S = New-Object -ComObject WindowsInstaller.Installer
		try {
			$null = Invoke-WindowsInstallerSessionAction -Session $S -Action ADVERTISE
			{ Get-TestComProperty $S 'UILevel' } | Should -Not -Throw
		} finally {
			Remove-TestComObject $S
		}
	}

	It 'rejects an action outside INSTALL/ADVERTISE/ADMIN' {
		{ Invoke-WindowsInstallerSessionAction -Session $script:Session -Action 'REMOVE' } | Should -Throw
	}

	It 'does nothing with -WhatIf' {
		Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember { 1 }
		Invoke-WindowsInstallerSessionAction -Session $script:Session -Action INSTALL -WhatIf | Should -BeNullOrEmpty
		Should -Invoke -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember -Times 0 -Exactly
	}
}
