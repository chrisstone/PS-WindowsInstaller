<#
.SYNOPSIS
   Sets the UILevel of the Windows Installer

.DESCRIPTION
   The function Set-WindowsInstallerInstallerUILevel sets the UILevel of the given Windows Installer object.
   UILevel is per-object state, so the Installer parameter is mandatory.

.PARAMETER UILevel
   The UILevel to be set. May be a combination of [MSI.MsiUILevel] flags.

.PARAMETER Installer
   The Windows Installer COM object to modify. It is not released by this function.

.EXAMPLE
   Set-WindowsInstallerInstallerUILevel -Installer $i -UILevel 'msiUILevelBasic, msiUILevelHideCancel'
#>
function Set-WindowsInstallerInstallerUILevel {
	[CmdletBinding(SupportsShouldProcess = $true)]
	param (
		[Parameter(Mandatory = $true)]
		[ValidateScript({ ([int]$_ -band 31) -le 5 })]
		[MSI.MsiUILevel] $UILevel,

		[Parameter(Mandatory = $true)]
		[System.__ComObject] $Installer
	)

	process {
		if ($PSCmdlet.ShouldProcess('Windows Installer object', "Set UILevel to $UILevel")) {
			Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'UILevel' -MemberType SetProperty -ArgumentList @($UILevel) | Out-Null
		}
	}
}
