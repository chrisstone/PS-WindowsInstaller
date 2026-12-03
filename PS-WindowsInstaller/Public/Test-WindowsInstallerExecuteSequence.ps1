<#
.SYNOPSIS
Checks if Windows Installer is currently executing an installation sequence.

.DESCRIPTION
The Test-WindowsInstallerExecuteSequence function uses a .NET Mutex object to
check if the Windows Installer is currently in use. It does this by attempting to
open the "Global\_MSIExecute" Mutex, which is held by the Windows Installer when
it is running an installation sequence. If the mutex exists but the caller lacks
permission to open it (non-elevated), an installation is still running, so $true is returned.
Unexpected errors produce a warning and return $false.

.EXAMPLE
Test-WindowsInstallerExecuteSequence -Verbose

Shows verbose messages describing whether the Windows Installer is in use.

.OUTPUTS
System.Boolean
This function returns $true if the Windows Installer is in use, and $false otherwise.
#>
function Test-WindowsInstallerExecuteSequence {
	[CmdletBinding()]
	[OutputType([System.Boolean])]
	param()

	$mutex = $null
	try {
		$mutex = [System.Threading.Mutex]::OpenExisting('Global\_MSIExecute')
		Write-Verbose 'MSI Installer is currently in use.'
		return $true
	} catch [System.Threading.WaitHandleCannotBeOpenedException] {
		Write-Verbose 'MSI Installer is not in use.'
	} catch [System.UnauthorizedAccessException] {
		Write-Verbose 'MSI Installer is currently in use (mutex exists but access was denied).'
		return $true
	} catch {
		Write-Warning "An unexpected error occurred: $_"
	} finally {
		if ($null -ne $mutex) {
			$mutex.Dispose()
		}
	}
	return $false
}
