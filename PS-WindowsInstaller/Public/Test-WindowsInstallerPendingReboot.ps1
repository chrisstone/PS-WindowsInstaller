<#
.SYNOPSIS
Checks if a reboot is pending due to a Windows Installer operation.

.DESCRIPTION
The Test-WindowsInstallerPendingReboot function checks the registry locations that indicate a reboot is pending:
a non-empty PendingFileRenameOperations value, the Component Based Servicing RebootPending key, and a non-zero
UpdateExeVolatile value. Missing keys or values are treated as "not pending" and write no errors.
Use -Verbose to see which check triggered.

.EXAMPLE
Test-WindowsInstallerPendingReboot

Returns $true if a reboot is pending, and $false otherwise.

.OUTPUTS
System.Boolean
This function returns $true if a reboot is pending and $false if it is not.
#>
function Test-WindowsInstallerPendingReboot {
	[CmdletBinding()]
	[OutputType([System.Boolean])]
	param()

	$Pending = Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name 'PendingFileRenameOperations' -ErrorAction SilentlyContinue
	if ($Pending -and @($Pending.PendingFileRenameOperations | Where-Object { $_ }).Count -gt 0) {
		Write-Verbose 'PendingFileRenameOperations is set.'
		return $true
	}

	if (Test-Path -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') {
		Write-Verbose 'Component Based Servicing RebootPending key exists.'
		return $true
	}

	$Volatile = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Updates' -Name 'UpdateExeVolatile' -ErrorAction SilentlyContinue
	if ($Volatile -and $null -ne $Volatile.UpdateExeVolatile -and $Volatile.UpdateExeVolatile -ne 0) {
		Write-Verbose 'UpdateExeVolatile is non-zero.'
		return $true
	}

	return $false
}
