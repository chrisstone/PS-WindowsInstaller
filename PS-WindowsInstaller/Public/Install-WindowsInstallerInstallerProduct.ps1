<#
.SYNOPSIS
	Installs a product using the Windows Installer.

.DESCRIPTION
	The function Install-WindowsInstallerInstallerProduct calls the InstallProduct method on a Windows Installer object.
	This installs (or reconfigures) software, so it supports -WhatIf and -Confirm.

.PARAMETER Installer
	The Windows Installer COM object. If not provided, a new one is created and released afterwards.

.PARAMETER PackagePath
	The full path to the existing .msi package to be installed.

.PARAMETER PropertyValues
	Command line property settings, e.g. "OPTION1=VALUE1","OPTION2=VALUE2". Multiple values are joined with a space
	into the single command line string InstallProduct expects. An empty string is passed when none are given.

.EXAMPLE
	Install-WindowsInstallerInstallerProduct -PackagePath "C:\Path\To\YourProduct.msi" -PropertyValues "OPTION1=VALUE1", "OPTION2=VALUE2"

.EXAMPLE
	Install-WindowsInstallerInstallerProduct -PackagePath "C:\Path\To\YourProduct.msi" -WhatIf

.NOTES
	https://learn.microsoft.com/en-us/windows/win32/msi/installer-installproduct
#>
function Install-WindowsInstallerInstallerProduct {
	[CmdletBinding(SupportsShouldProcess = $true)]
	param (
		[Parameter(Mandatory = $false)]
		[System.__ComObject]	$Installer = (New-Object -ComObject WindowsInstaller.Installer),

		[Parameter(Mandatory = $true)]
		[ValidateScript({
				if (-not (Test-Path -LiteralPath $_ -PathType Leaf)) { throw "Package not found: '$_'" }
				if ([System.IO.Path]::GetExtension($_) -ne '.msi') { throw "Package must have a .msi extension: '$_'" }
				$true
			})]
		[string]				$PackagePath,

		[Parameter(Mandatory = $false)]
		[string[]]				$PropertyValues = $null
	)

	Process {
		$CommandLine = ''
		if ($PropertyValues) {
			$CommandLine = (@($PropertyValues) -join ' ')
		}

		# COM resolves relative paths against the process working directory, not $PWD; pass a full path.
		$FullPath = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($PackagePath)
		if ($PSCmdlet.ShouldProcess($FullPath, 'Install product')) {
			Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'InstallProduct' -MemberType Method -ArgumentList @($FullPath, $CommandLine)
		}
	}

	End {
		if (-not $PSBoundParameters.ContainsKey('Installer')) {
			[System.Runtime.Interopservices.Marshal]::ReleaseComObject($Installer) | Out-Null
		}
	}
}
