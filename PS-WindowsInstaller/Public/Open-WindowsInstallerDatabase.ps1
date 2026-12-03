<#
.SYNOPSIS
   Opens a Windows Installer Database

.DESCRIPTION
   The function Open-WindowsInstallerDatabase creates a Windows Installer database object from a given database path.
   It utilizes a Windows Installer COM object for this purpose.
   The default open mode is read-only. To modify a database open it with a writable mode
   (e.g. msiOpenDatabaseModeTransact) and call Close-WindowsInstallerDatabase -Commit to persist changes.
   The path must exist unless a Create open mode is used.

.PARAMETER DatabasePath
   The path to the Windows Installer Database (.msi) file. This can be passed by value or from pipeline input.

.PARAMETER Installer
   A Windows Installer COM object. If not provided, the function will create a new one.

.PARAMETER OpenMode
   The MSI.MsiOpenDatabaseMode used to open the database. Default is msiOpenDatabaseModeReadOnly.

.OUTPUTS
	WindowsInstaller.Database object

.EXAMPLE
   Open-WindowsInstallerDatabase -DatabasePath "C:\Path\To\YourDatabase.msi"

.EXAMPLE
   "C:\Path\To\YourDatabase.msi" | Open-WindowsInstallerDatabase

.EXAMPLE
   Open-WindowsInstallerDatabase -DatabasePath "C:\Path\To\YourDatabase.msi" -OpenMode msiOpenDatabaseModeTransact
#>
function Open-WindowsInstallerDatabase {
	[CmdletBinding()]
	param (
		[Parameter(Mandatory = $true, ValueFromPipeline = $true)]
		[string]				$DatabasePath,

		[Parameter(Mandatory = $false)]
		[System.__ComObject]	$Installer = (New-Object -ComObject WindowsInstaller.Installer),

		[Parameter(Mandatory = $false)]
		[MSI.MsiOpenDatabaseMode]	$OpenMode = 'msiOpenDatabaseModeReadOnly'
	)

	Process {
		# COM resolves relative paths against the process working directory, not $PWD; pass a full path.
		$FullPath = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($DatabasePath)
		$IsCreate = ($OpenMode -eq [MSI.MsiOpenDatabaseMode]::msiOpenDatabaseModeCreate) -or ($OpenMode -eq [MSI.MsiOpenDatabaseMode]::msiOpenDatabaseModeCreateDirect)
		if (-not $IsCreate -and -not (Test-Path -LiteralPath $FullPath -PathType Leaf)) {
			throw "Database not found: '$DatabasePath'"
		}
		return Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'OpenDatabase' -MemberType Method -ArgumentList @($FullPath, $OpenMode)
	}

	End {
		if (-not $PSBoundParameters.ContainsKey('Installer')) {
			[System.Runtime.Interopservices.Marshal]::ReleaseComObject($Installer) | Out-Null
		}
	}
}
