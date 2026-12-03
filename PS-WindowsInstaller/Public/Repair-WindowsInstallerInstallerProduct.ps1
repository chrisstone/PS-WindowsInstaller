<#
.SYNOPSIS
    Reinstalls (repairs) a Windows Installer product.

.DESCRIPTION
    This function uses the Windows Installer object to reinstall (repair) a product based on its product code.
    The reinstall mode controls which parts of the product are reinstalled. The default matches the Windows
    Installer default REINSTALLMODE "omus": FileOlderVersion, MachineData, UserData and Shortcut.
    The old name Reinstall-WindowsInstallerInstallerProduct remains available as an alias.

.PARAMETER Installer
    Specifies an existing Windows Installer object. If not provided, a new instance is created (and released when the function ends).
    An object supplied by the caller is never released.

.PARAMETER ProductCode
    Specifies the product code of the application to repair. Mandatory; must be a GUID in braces.

.PARAMETER ReinstallMode
    Specifies the reinstall mode as one or more [MSI.MsiReinstallMode] flags.
    Defaults to FileOlderVersion, MachineData, UserData, Shortcut ("omus").

.EXAMPLE
    Repair-WindowsInstallerInstallerProduct -ProductCode '{YOUR-PRODUCT-CODE-GUID}' -ReinstallMode 'msiReinstallModeFileOlderVersion, msiReinstallModeMachineData'

    Repairs the product using the older-version file check and machine data reinstall flags only.

.EXAMPLE
    $installer = New-Object -ComObject WindowsInstaller.Installer
    Repair-WindowsInstallerInstallerProduct -Installer $installer -ProductCode '{YOUR-PRODUCT-CODE-GUID}' -WhatIf

    Shows what would happen when repairing the product using an existing Windows Installer object.

.NOTES
    https://learn.microsoft.com/en-us/windows/win32/msi/reinstallmode
#>
function Repair-WindowsInstallerInstallerProduct {
	[CmdletBinding(SupportsShouldProcess = $true)]
	[Alias('Reinstall-WindowsInstallerInstallerProduct')]
	param (
		[Parameter(Mandatory = $false)]
		[System.__ComObject]	$Installer = (New-Object -ComObject WindowsInstaller.Installer),

		[Parameter(Mandatory = $true, ValueFromPipeline = $true)]
		[ValidatePattern('^(\{[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}\})$')]
		[string]				$ProductCode,

		[Parameter(Mandatory = $false)]
		[MSI.MsiReinstallMode]	$ReinstallMode = ([MSI.MsiReinstallMode]'msiReinstallModeFileOlderVersion, msiReinstallModeMachineData, msiReinstallModeUserData, msiReinstallModeShortcut')
	)

	process {
		if ($PSCmdlet.ShouldProcess($ProductCode, "Reinstall product ($ReinstallMode)")) {
			Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'ReinstallProduct' -MemberType Method -ArgumentList @($ProductCode, $ReinstallMode) | Out-Null
		}
	}

	end {
		if (-not $PSBoundParameters.ContainsKey('Installer')) {
			[System.Runtime.InteropServices.Marshal]::ReleaseComObject($Installer) | Out-Null
		}
	}
}
