<#
.SYNOPSIS
   Retrieves the UILevel of the Windows Installer

.DESCRIPTION
   The function Get-WindowsInstallerInstallerUILevel gets the UILevel of a Windows Installer object.
   If no Installer is supplied, a new one is created (and released afterwards), which returns the default UI level.

.PARAMETER Installer
   An existing Windows Installer COM object. Accepts pipeline input. A caller-supplied object is never released.

.EXAMPLE
   Get-WindowsInstallerInstallerUILevel

.EXAMPLE
   $i | Get-WindowsInstallerInstallerUILevel

.OUTPUTS
   MSI.MsiUILevel
#>
function Get-WindowsInstallerInstallerUILevel {
	[CmdletBinding()]
	[OutputType([MSI.MsiUILevel])]
	param (
		[Parameter(Mandatory = $false, ValueFromPipeline = $true)]
		[System.__ComObject]	$Installer = (New-Object -ComObject WindowsInstaller.Installer)
	)

	process {
		[MSI.MsiUILevel](Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'UILevel' -MemberType GetProperty)
	}

	end {
		if (-not $PSBoundParameters.ContainsKey('Installer')) {
			[System.Runtime.InteropServices.Marshal]::ReleaseComObject($Installer) | Out-Null
		}
	}
}
