BeforeAll {
	Import-Module "$PSScriptRoot\..\PS-WindowsInstaller\PS-WindowsInstaller.psd1" -Force
}

Describe 'Test-WindowsInstallerPendingReboot' {
	BeforeEach {
		# Default: nothing pending. Individual tests override the relevant registry lookup.
		Mock -ModuleName PS-WindowsInstaller Get-ItemProperty { $null }
		Mock -ModuleName PS-WindowsInstaller Test-Path { $false }
	}

	It 'returns $false with no error records when no keys or values exist' {
		Mock -ModuleName PS-WindowsInstaller Get-ItemProperty {
			$null
		}
		$Result = Test-WindowsInstallerPendingReboot -ErrorVariable Errs
		$Result | Should -BeFalse
		$Result | Should -BeOfType [bool]
		@($Errs).Count | Should -Be 0
	}

	It 'does not treat a missing HKLM:\SOFTWARE\Microsoft\Updates key as pending (regression)' {
		Mock -ModuleName PS-WindowsInstaller Get-ItemProperty { $null } -ParameterFilter { $Path -like '*Microsoft\Updates' }
		Test-WindowsInstallerPendingReboot | Should -BeFalse
	}

	It 'returns $true when PendingFileRenameOperations has values' {
		Mock -ModuleName PS-WindowsInstaller Get-ItemProperty {
			[pscustomobject]@{ PendingFileRenameOperations = @('\??\C:\old.dll', '') }
		} -ParameterFilter { $Name -eq 'PendingFileRenameOperations' }
		Test-WindowsInstallerPendingReboot | Should -BeTrue
	}

	It 'reads PendingFileRenameOperations as a value of the Session Manager key' {
		Test-WindowsInstallerPendingReboot | Out-Null
		Should -Invoke -ModuleName PS-WindowsInstaller Get-ItemProperty -ParameterFilter {
			$Path -like '*Control\Session Manager' -and $Name -eq 'PendingFileRenameOperations'
		}
	}

	It 'returns $false when PendingFileRenameOperations is empty' {
		Mock -ModuleName PS-WindowsInstaller Get-ItemProperty {
			[pscustomobject]@{ PendingFileRenameOperations = @('', $null) }
		} -ParameterFilter { $Name -eq 'PendingFileRenameOperations' }
		Test-WindowsInstallerPendingReboot | Should -BeFalse
	}

	It 'returns $false when the value exists but is $null' {
		Mock -ModuleName PS-WindowsInstaller Get-ItemProperty {
			[pscustomobject]@{ PendingFileRenameOperations = $null }
		} -ParameterFilter { $Name -eq 'PendingFileRenameOperations' }
		Test-WindowsInstallerPendingReboot | Should -BeFalse
	}

	It 'returns $true when the Component Based Servicing RebootPending key exists' {
		Mock -ModuleName PS-WindowsInstaller Test-Path { $true } -ParameterFilter { $Path -like '*Component Based Servicing\RebootPending' }
		Test-WindowsInstallerPendingReboot | Should -BeTrue
	}

	It 'returns $true when UpdateExeVolatile is non-zero' {
		Mock -ModuleName PS-WindowsInstaller Get-ItemProperty {
			[pscustomobject]@{ UpdateExeVolatile = 1 }
		} -ParameterFilter { $Name -eq 'UpdateExeVolatile' }
		Test-WindowsInstallerPendingReboot | Should -BeTrue
	}

	It 'returns $false when UpdateExeVolatile is zero' {
		Mock -ModuleName PS-WindowsInstaller Get-ItemProperty {
			[pscustomobject]@{ UpdateExeVolatile = 0 }
		} -ParameterFilter { $Name -eq 'UpdateExeVolatile' }
		Test-WindowsInstallerPendingReboot | Should -BeFalse
	}

	It 'returns $false when UpdateExeVolatile is absent from an existing key' {
		Mock -ModuleName PS-WindowsInstaller Get-ItemProperty {
			[pscustomobject]@{ Other = 1 }
		} -ParameterFilter { $Name -eq 'UpdateExeVolatile' }
		Test-WindowsInstallerPendingReboot | Should -BeFalse
	}

	It 'returns a boolean on the real machine without writing errors (read-only)' {
		Remove-Module PS-WindowsInstaller -Force
		Import-Module "$PSScriptRoot\..\PS-WindowsInstaller\PS-WindowsInstaller.psd1" -Force
		$Result = Test-WindowsInstallerPendingReboot -ErrorVariable Errs
		$Result | Should -BeOfType [bool]
		@($Errs).Count | Should -Be 0
	}
}

Describe 'Test-WindowsInstallerExecuteSequence' {
	# The mutex lookup is a static .NET call and cannot be mocked, and creating Global\_MSIExecute here
	# would interfere with real installs, so the UnauthorizedAccessException branch is not exercised directly.
	It 'returns a boolean and does not throw' {
		$Result = $null
		{ $script:Result = Test-WindowsInstallerExecuteSequence } | Should -Not -Throw
		$script:Result | Should -BeOfType [bool]
	}

	It 'handles the unauthorised/not-found branches by emitting only a single boolean' {
		@(Test-WindowsInstallerExecuteSequence).Count | Should -Be 1
	}
}
