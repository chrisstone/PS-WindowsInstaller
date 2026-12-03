<#
.SYNOPSIS
   Invokes an action on a Windows Installer Session.

.DESCRIPTION
   The function Invoke-WindowsInstallerSessionAction calls the DoAction method on a given Windows Installer Session.
   The Session is owned by the caller and is NOT released; use Remove-WindowsInstallerObject when finished with it.
   INSTALL changes the system, so the function supports -WhatIf and -Confirm.

.PARAMETER Session
   The Windows Installer Session COM object.

.PARAMETER Action
   The action to invoke. Must be one of 'INSTALL', 'ADVERTISE', or 'ADMIN'.

.EXAMPLE
   Invoke-WindowsInstallerSessionAction -Session $Session -Action "INSTALL"

.OUTPUTS
   MSI.MsiDoActionStatus

.NOTES
   Success is msiDoActionStatusSuccess (1); failure is msiDoActionStatusFailure (3).
#>
function Invoke-WindowsInstallerSessionAction {
	[CmdletBinding(SupportsShouldProcess = $true)]
	[OutputType([MSI.MsiDoActionStatus])]
	param (
		[Parameter(Mandatory = $true, ValueFromPipeline = $true)]
		[System.__ComObject] $Session,

		[Parameter(Mandatory = $true)]
		[ValidateSet('INSTALL', 'ADVERTISE', 'ADMIN')]
		[string] $Action
	)

	process {
		if ($PSCmdlet.ShouldProcess('Windows Installer session', "Run action $Action")) {
			[MSI.MsiDoActionStatus](Invoke-WindowsInstallerComMember -InputObject $Session -Name 'DoAction' -MemberType Method -ArgumentList @($Action))
		}
	}
}
