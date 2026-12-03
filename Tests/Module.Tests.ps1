BeforeDiscovery {
	$ModuleRoot = Join-Path $PSScriptRoot '..\PS-WindowsInstaller'
	$PublicFiles = @(Get-ChildItem -Path (Join-Path $ModuleRoot 'Public') -Filter '*.ps1' -File)
	$FunctionCases = foreach ($File in $PublicFiles) {
		$Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
		$FileBase = $File.BaseName
		$Func = $Ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $FileBase }, $true)
		$ParamNames = @()
		if ($Func -and $Func.Body.ParamBlock) {
			$ParamNames = @($Func.Body.ParamBlock.Parameters | ForEach-Object { $_.Name.VariablePath.UserPath })
		}
		$Help = if ($Func) { $Func.GetHelpContent() } else { $null }
		@{
			Name         = $FileBase
			HasFunc      = [bool]$Func
			Synopsis     = if ($Help) { $Help.Synopsis } else { $null }
			Description  = if ($Help) { $Help.Description } else { $null }
			ExampleCount = if ($Help) { @($Help.Examples).Count } else { 0 }
			ParamNames   = $ParamNames
			HelpParams   = if ($Help) { @($Help.Parameters.Keys) } else { @() }
		}
	}
	$ParamCases = foreach ($Case in $FunctionCases) {
		foreach ($P in $Case.ParamNames) {
			@{ Name = $Case.Name; Param = $P; HelpParams = $Case.HelpParams }
		}
	}
}

BeforeAll {
	$ModuleRoot = Join-Path $PSScriptRoot '..\PS-WindowsInstaller'
	$ManifestPath = Join-Path $ModuleRoot 'PS-WindowsInstaller.psd1'
	$PublicNames = @(Get-ChildItem -Path (Join-Path $ModuleRoot 'Public') -Filter '*.ps1' -File | ForEach-Object BaseName)
}

Describe 'Module manifest' {
	It 'passes Test-ModuleManifest' {
		{ Test-ModuleManifest -Path $ManifestPath -ErrorAction Stop } | Should -Not -Throw
	}

	It 'lists exactly the Public function files in FunctionsToExport' {
		$Manifest = Import-PowerShellDataFile -Path $ManifestPath
		@($Manifest.FunctionsToExport | Sort-Object) | Should -Be @($PublicNames | Sort-Object)
	}

	It 'lists the Reinstall alias in AliasesToExport' {
		$Manifest = Import-PowerShellDataFile -Path $ManifestPath
		$Manifest.AliasesToExport | Should -Contain 'Reinstall-WindowsInstallerInstallerProduct'
	}
}

Describe 'Module import' {
	It 'imports without warnings' {
		$Output = & { Import-Module $ManifestPath -Force 3>&1 }
		@($Output | Where-Object { $_ -is [System.Management.Automation.WarningRecord] }) | Should -BeNullOrEmpty
	}

	Context 'exports' {
		BeforeAll {
			Import-Module $ManifestPath -Force
			$Module = Get-Module PS-WindowsInstaller
		}

		It 'exports exactly the Public function files' {
			@($Module.ExportedFunctions.Keys | Sort-Object) | Should -Be @($PublicNames | Sort-Object)
		}

		It 'exports exactly the manifest FunctionsToExport' {
			$Manifest = Import-PowerShellDataFile -Path $ManifestPath
			@($Module.ExportedFunctions.Keys | Sort-Object) | Should -Be @($Manifest.FunctionsToExport | Sort-Object)
		}

		It 'exports the Reinstall alias pointing at Repair' {
			$Module.ExportedAliases.Keys | Should -Contain 'Reinstall-WindowsInstallerInstallerProduct'
			$Module.ExportedAliases['Reinstall-WindowsInstallerInstallerProduct'].ResolvedCommandName | Should -Be 'Repair-WindowsInstallerInstallerProduct'
		}

		It 'does not export the private helper' {
			$Module.ExportedFunctions.Keys | Should -Not -Contain 'Invoke-WindowsInstallerComMember'
		}

		It 'loads the MSI enumerations as [Flags] where combinable' {
			('MSI.MsiInstallState' -as [type]) | Should -Not -BeNullOrEmpty
			('MSI.MsiUILevel' -as [type]).IsDefined([System.FlagsAttribute], $false) | Should -BeTrue
			('MSI.MsiReinstallMode' -as [type]).IsDefined([System.FlagsAttribute], $false) | Should -BeTrue
		}
	}
}

Describe 'Function conventions: <Name>' -ForEach $FunctionCases {
	It 'is defined in its own file' {
		$HasFunc | Should -BeTrue
	}

	It 'uses an approved verb' {
		$Verb = ($Name -split '-')[0]
		(Get-Verb).Verb | Should -Contain $Verb
	}

	It 'has a synopsis' {
		$Synopsis | Should -Not -BeNullOrEmpty
	}

	It 'has a description' {
		$Description | Should -Not -BeNullOrEmpty
	}

	It 'has at least one example' {
		$ExampleCount | Should -BeGreaterThan 0
	}
}

Describe 'Parameter help' {
	It '<Name> documents -<Param>' -ForEach $ParamCases {
		$HelpParams | Should -Contain $Param.ToUpperInvariant()
	}
}
