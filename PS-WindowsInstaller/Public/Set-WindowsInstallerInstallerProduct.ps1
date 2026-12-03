<#
.SYNOPSIS
   Configures a Windows Installer Product

.DESCRIPTION
   The function Set-WindowsInstallerInstallerProduct configures a Windows Installer product using a given product code,
   install level and install state (Installer.ConfigureProduct). This changes installed software, so it supports -WhatIf.

.PARAMETER ProductCode
   The product code (GUID in braces) of the Windows Installer Product.

.PARAMETER InstallState
   The install state to configure the product to (MSI.MsiInstallState, range 1-5).

.PARAMETER Installer
   A Windows Installer COM object. If not provided, the function will create a new one.

.PARAMETER InstallLevel
   The install level of the Windows Installer Product. Default value is 0.

.EXAMPLE
   Set-WindowsInstallerInstallerProduct -ProductCode "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}" -InstallState 3 -WhatIf

.EXAMPLE
   "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}" | Set-WindowsInstallerInstallerProduct -InstallState 3
#>
function Set-WindowsInstallerInstallerProduct {
	[CmdletBinding(SupportsShouldProcess = $true)]
	param (
		[Parameter(Mandatory = $true, ValueFromPipeline = $true)]
		[ValidatePattern('^(\{[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}\})$')]
		[string]				$ProductCode,

		[Parameter(Mandatory = $true)]
		[ValidateRange(1, 5)]
		[MSI.MsiInstallState]		$InstallState,

		[Parameter(Mandatory = $false)]
		[System.__ComObject]	$Installer = (New-Object -ComObject WindowsInstaller.Installer),

		[Parameter(Mandatory = $false)]
		[ValidateRange(0, 65535)]
		[int]					$InstallLevel = 0
	)

	Process {
		if ($PSCmdlet.ShouldProcess("Product Code: $ProductCode", 'Configure product')) {
			return Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'ConfigureProduct' -MemberType Method -ArgumentList @($ProductCode, $InstallLevel, $InstallState)
		}
	}

	End {
		if (-not $PSBoundParameters.ContainsKey('Installer')) {
			[System.Runtime.Interopservices.Marshal]::ReleaseComObject($Installer) | Out-Null
		}
	}
}
