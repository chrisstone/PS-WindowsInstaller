<#
.SYNOPSIS
   Creates a new Windows Installer COM object.

.DESCRIPTION
   The function New-WindowsInstallerInstaller creates a new WindowsInstaller.Installer COM object.
   Release it with Remove-WindowsInstallerObject when finished.

.EXAMPLE
   $Installer = New-WindowsInstallerInstaller
#>
function New-WindowsInstallerInstaller {
	[CmdletBinding(SupportsShouldProcess = $true)]
	[OutputType([System.__ComObject])]
	Param()

	Process {
		if ($PSCmdlet.ShouldProcess("WindowsInstaller.Installer", "Create new COM object")) {
			return (New-Object -ComObject WindowsInstaller.Installer)
		}
	}

}
