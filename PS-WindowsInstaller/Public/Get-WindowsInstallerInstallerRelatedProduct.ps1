<#
.SYNOPSIS
This function retrieves the product codes of installed products related to the given upgrade code.

.DESCRIPTION
The Get-WindowsInstallerInstallerRelatedProduct function uses the Windows Installer COM object to get the product codes of all
products that derive from a product associated with the given upgrade code. Each product code is emitted as an individual string.

.PARAMETER UpgradeCode
The upgrade code (GUID in braces) to look for. Multiple upgrade codes can be piped in.

.PARAMETER Installer
An optional WindowsInstaller.Installer COM object. If not provided, the function creates a new one.

.EXAMPLE
Get-WindowsInstallerInstallerRelatedProduct -UpgradeCode "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"

.EXAMPLE
"{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}", "{YYYYYYYY-YYYY-YYYY-YYYY-YYYYYYYYYYYY}" | Get-WindowsInstallerInstallerRelatedProduct
#>
function Get-WindowsInstallerInstallerRelatedProduct {
	[CmdletBinding()]
	[OutputType([String])]
	param(
		[Parameter(Mandatory = $true, ValueFromPipeline = $true)]
		[ValidatePattern('^(\{[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}\})$')]
		[string]				$UpgradeCode,

		[Parameter(Mandatory = $false, HelpMessage = 'WindowsInstaller.Installer ComObject')]
		[System.__ComObject]	$Installer = (New-Object -ComObject WindowsInstaller.Installer)
	)

	process {
		Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'RelatedProducts' -MemberType GetProperty -ArgumentList @($UpgradeCode)
	}

	end {
		if (-not $PSBoundParameters.ContainsKey('Installer')) {
			[System.Runtime.Interopservices.Marshal]::ReleaseComObject($Installer) | Out-Null
		}
	}
}
