<#
.SYNOPSIS
   Opens a Windows Installer product

.DESCRIPTION
   The function Open-WindowsInstallerProduct opens an installed Windows Installer product and returns a Session object.

.PARAMETER ProductCode
   The Product Code (GUID in braces) of the Windows Installer product.

.PARAMETER Installer
   A Windows Installer COM object. If not provided, a new one is created.

.OUTPUTS
	WindowsInstaller.Session object

.EXAMPLE
   $Session = Open-WindowsInstallerProduct -ProductCode "{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}"
#>
function Open-WindowsInstallerProduct {
	[CmdletBinding()]
	param (
		[Parameter(Mandatory = $true)]
		[ValidatePattern('^(\{[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}\})$')]
		[string] $ProductCode,

		[Parameter(Mandatory = $false)]
		[System.__ComObject] $Installer = (New-Object -ComObject WindowsInstaller.Installer)
	)

	Process {
		return Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'OpenProduct' -MemberType Method -ArgumentList @($ProductCode)
	}

	End {
		if (-not $PSBoundParameters.ContainsKey('Installer')) {
			[System.Runtime.Interopservices.Marshal]::ReleaseComObject($Installer) | Out-Null
		}
	}
}
