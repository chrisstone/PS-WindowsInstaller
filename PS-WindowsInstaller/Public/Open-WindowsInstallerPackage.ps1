<#
.SYNOPSIS
   Opens a Windows Installer package

.DESCRIPTION
   The function Open-WindowsInstallerPackage opens a Windows Installer package and returns a Session object.

.PARAMETER PackagePath
   The path to the existing Windows Installer package (.msi) file.

.PARAMETER Installer
   A Windows Installer COM object. If not provided, a new one is created.

.OUTPUTS
	WindowsInstaller.Session object

.EXAMPLE
   $Session = Open-WindowsInstallerPackage -PackagePath "C:\Path\To\YourPackage.msi"
#>
function Open-WindowsInstallerPackage {
	[CmdletBinding()]
	param (
		[Parameter(Mandatory = $true)]
		[ValidateScript({
				if (-not (Test-Path -LiteralPath $_ -PathType Leaf)) { throw "Package not found: '$_'" }
				$true
			})]
		[string] $PackagePath,

		[Parameter(Mandatory = $false)]
		[System.__ComObject] $Installer = (New-Object -ComObject WindowsInstaller.Installer)
	)

	Process {
		# COM resolves relative paths against the process working directory, not $PWD; pass a full path.
		$FullPath = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($PackagePath)
		return Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'OpenPackage' -MemberType Method -ArgumentList @($FullPath)
	}

	End {
		if (-not $PSBoundParameters.ContainsKey('Installer')) {
			[System.Runtime.Interopservices.Marshal]::ReleaseComObject($Installer) | Out-Null
		}
	}
}
