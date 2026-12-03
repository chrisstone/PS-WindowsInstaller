<#
.SYNOPSIS
This function retrieves the installation state of the given product code.

.DESCRIPTION
The Get-WindowsInstallerInstallerProductState function uses the Windows Installer COM object to get the installation state
(MSI.MsiInstallState) of a product. Multiple product codes can be piped in.

.PARAMETER ProductCode
The product code (GUID in braces) to check the state for.

.PARAMETER Installer
An optional WindowsInstaller.Installer COM object. If not provided, the function creates a new one.

.EXAMPLE
Get-WindowsInstallerInstallerProductState -ProductCode "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"

.EXAMPLE
"{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}", "{YYYYYYYY-YYYY-YYYY-YYYY-YYYYYYYYYYYY}" | Get-WindowsInstallerInstallerProductState
#>
function Get-WindowsInstallerInstallerProductState {
	[CmdletBinding()]
	[OutputType([MSI.MsiInstallState])]
	param(
		[Parameter(Mandatory = $true, ValueFromPipeline = $true)]
		[ValidatePattern('^(\{[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}\})$')]
		[string]				$ProductCode,

		[Parameter(Mandatory = $false, HelpMessage = 'WindowsInstaller.Installer ComObject')]
		[System.__ComObject]	$Installer = (New-Object -ComObject WindowsInstaller.Installer)
	)

	process {
		[MSI.MsiInstallState](Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'ProductState' -MemberType GetProperty -ArgumentList @($ProductCode))
	}

	end {
		if (-not $PSBoundParameters.ContainsKey('Installer')) {
			[System.Runtime.Interopservices.Marshal]::ReleaseComObject($Installer) | Out-Null
		}
	}
}
