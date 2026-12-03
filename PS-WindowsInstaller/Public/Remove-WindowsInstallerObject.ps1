<#
.SYNOPSIS
Releases a Windows Installer COM object.

.DESCRIPTION
The Remove-WindowsInstallerObject function uses [System.Runtime.Interopservices.Marshal]::ReleaseComObject
to release a COM object (Installer, Session, Database, View, Record, ...) obtained from the Windows Installer.
Release errors are reported with Write-Warning rather than thrown.

.PARAMETER InputObject
The COM object to release. May be passed from the pipeline.

.EXAMPLE
Remove-WindowsInstallerObject -InputObject $myInstaller

Releases the COM object referenced by $myInstaller.

.EXAMPLE
$Installer | Remove-WindowsInstallerObject

.INPUTS
[System.__ComObject]
You can pipe a COM object to Remove-WindowsInstallerObject.

.OUTPUTS
None. This function does not produce any output.

.NOTES
If the 'ShouldProcess' confirmation is denied, the COM object will not be released.
#>
function Remove-WindowsInstallerObject {
	[CmdletBinding(SupportsShouldProcess = $true)]
	Param(
		[Parameter(Mandatory = $true, ValueFromPipeline = $true)]
		[System.__ComObject]		$InputObject
	)

	Process {
		try {
			if ($PSCmdlet.ShouldProcess("WindowsInstaller", "Remove COM object")) {
				[System.Runtime.Interopservices.Marshal]::ReleaseComObject($InputObject) | Out-Null
			}
		} catch {
			Write-Warning "Failed to release COM object: $_"
		}
	}
}
