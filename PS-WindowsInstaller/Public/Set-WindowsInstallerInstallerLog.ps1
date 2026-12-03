<#
.SYNOPSIS
	Enables or disables Windows Installer logging for the current process.

.DESCRIPTION
	Calls Installer.EnableLog, which enables logging of the selected message types for all subsequent
	installation sessions in the current process space. Passing an empty LogFile turns logging off.
	The directory of LogFile must already exist; Windows Installer does not create it.
	An existing log file is overwritten unless the '+' mode character is used.
	See https://learn.microsoft.com/en-us/windows/win32/msi/installer-enablelog

.PARAMETER LogMode
	Letters for the message types to log: i w e f a r u c m v p x o, plus '+' (append to an existing
	log) and '!' (flush each line). The '*' wildcard (all types except v and x, as with msiexec /l*) is also accepted.
	Case-insensitive. A value consisting only of '+' and/or '!' is rejected.

.PARAMETER LogFile
	The full path to the log file. Use an empty string ("") to turn logging off.

.PARAMETER Installer
	The Windows Installer COM object that logging is enabled on.

.EXAMPLE
	Set-WindowsInstallerInstallerLog -Installer $Installer -LogMode "voicewarmup" -LogFile "C:\Temp\install.log"

.EXAMPLE
	Set-WindowsInstallerInstallerLog -Installer $Installer -LogMode '*v' -LogFile "C:\Temp\install.log"

.EXAMPLE
	Set-WindowsInstallerInstallerLog -Installer $Installer -LogMode 'v' -LogFile ""  # Disables logging
#>
function Set-WindowsInstallerInstallerLog {
	[CmdletBinding(SupportsShouldProcess = $true)]
	param (
		[Parameter(Mandatory = $true)]
		[ValidatePattern('^(?![+!]+$)[*iwefarucmvpxo+!]+$')]
		[string] $LogMode,

		[Parameter(Mandatory = $true)]
		[AllowEmptyString()]
		[ValidateScript({ ($_ -eq '') -or (Test-Path -LiteralPath $_ -IsValid) })]
		[string] $LogFile,

		[Parameter(Mandatory = $true)]
		[System.__ComObject] $Installer
	)

	Process {
		if ($PSCmdlet.ShouldProcess("WindowsInstaller.Installer", "Enable log")) {
			Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'EnableLog' -MemberType Method -ArgumentList @($LogMode, $LogFile)
		}
	}
}
