@{
	RootModule           = 'PS-WindowsInstaller.psm1'
	ModuleVersion        = '1.0.0'
	GUID                 = '6be38250-2efb-4cdf-b146-8079af82e8ac'
	Author               = 'Christopher T. Stone'
	CompanyName          = 'Unknown'
	Copyright            = '(c) 2023 Christopher T. Stone. All rights reserved.'
	Description          = 'PowerShell Module to wrap the WindowsInstaller Objects, Methods, and Properties'
	PowerShellVersion    = '5.1'
	CompatiblePSEditions = @('Desktop', 'Core')
	FunctionsToExport    = @(
		'Close-WindowsInstallerDatabase'
		'Get-WindowsInstallerDatabaseTable'
		'Get-WindowsInstallerInstallerProduct'
		'Get-WindowsInstallerInstallerProductInfo'
		'Get-WindowsInstallerInstallerProductState'
		'Get-WindowsInstallerInstallerRelatedProduct'
		'Get-WindowsInstallerInstallerUILevel'
		'Get-WindowsInstallerSessionInstaller'
		'Get-WindowsInstallerSessionProperty'
		'Install-WindowsInstallerInstallerProduct'
		'Invoke-WindowsInstallerSessionAction'
		'New-WindowsInstallerInstaller'
		'Open-WindowsInstallerDatabase'
		'Open-WindowsInstallerPackage'
		'Open-WindowsInstallerProduct'
		'Remove-WindowsInstallerObject'
		'Repair-WindowsInstallerInstallerProduct'
		'Set-WindowsInstallerInstallerLog'
		'Set-WindowsInstallerInstallerProduct'
		'Set-WindowsInstallerInstallerUILevel'
		'Set-WindowsInstallerSessionProperty'
		'Test-WindowsInstallerExecuteSequence'
		'Test-WindowsInstallerPendingReboot'
	)
	CmdletsToExport      = @()
	VariablesToExport    = @()
	AliasesToExport      = @('Reinstall-WindowsInstallerInstallerProduct')
	PrivateData          = @{
		PSData = @{
			Tags         = @('WindowsInstaller', 'MSI', 'Installer', 'Windows')
			ProjectUri   = 'https://github.com/chrisstone/PS-WindowsInstaller'
			LicenseUri   = 'https://github.com/chrisstone/PS-WindowsInstaller/blob/main/LICENSE'
			Prerelease   = 'AutoPopulated'
		}
	}
}
