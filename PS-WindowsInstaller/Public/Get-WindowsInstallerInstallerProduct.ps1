<#
.SYNOPSIS
This function retrieves the product codes of all products installed by the Windows Installer.

.DESCRIPTION
Reads the Installer.Products property. Each product code is emitted to the pipeline as an individual string.

.PARAMETER Installer
An optional WindowsInstaller.Installer COM object. If not provided, the function creates a new one.

.EXAMPLE
PS C:\> Get-WindowsInstallerInstallerProduct

.EXAMPLE
PS C:\> $installer = New-Object -ComObject WindowsInstaller.Installer
PS C:\> Get-WindowsInstallerInstallerProduct -Installer $installer
#>
function Get-WindowsInstallerInstallerProduct {
	[CmdletBinding()]
	[OutputType([String])]
	param(
		[Parameter(Mandatory = $false, HelpMessage = 'WindowsInstaller.Installer ComObject')]
		[System.__ComObject]	$Installer = (New-Object -ComObject WindowsInstaller.Installer)
	)

	process {
		Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'Products' -MemberType GetProperty
	}

	end {
		if (-not $PSBoundParameters.ContainsKey('Installer')) {
			[System.Runtime.Interopservices.Marshal]::ReleaseComObject($Installer) | Out-Null
		}
	}
}
