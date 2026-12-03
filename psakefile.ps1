Properties {
	$ProjectRoot = (Resolve-Path $PSScriptRoot).Path
	$ModuleName = 'PS-WindowsInstaller'
	$ModuleRoot = Join-Path $ProjectRoot $ModuleName
	$OutputRoot = Join-Path $ProjectRoot 'Output'
	$OutputModuleRoot = Join-Path $OutputRoot $ModuleName
	$Repository = 'PSGallery'
}

TaskSetup {
	Write-Output "".PadRight(70, '-')
}

Task Default -depends Test

Task Init {
	Set-Location $ProjectRoot
	Set-BuildEnvironment -Force
	"Build System Details:"
	Get-Item ENV:BH*
}

Task Test -depends Init {
	if (-not (Test-Path $OutputRoot)) {
		$null = New-Item -Path $OutputRoot -ItemType Directory
	}

	# PSScriptAnalyzer
	Import-Module PSScriptAnalyzer
	$issues = @(Invoke-ScriptAnalyzer -Path $ModuleRoot -Recurse -Settings (Join-Path $ProjectRoot 'PSScriptAnalyzerSettings.psd1'))
	$errors = @($issues | Where-Object { $_.Severity -eq 'Error' })
	$warnings = @($issues | Where-Object { $_.Severity -eq 'Warning' })
	if ($issues.Count -gt 0) {
		$issues | Format-Table -Property Severity, RuleName, ScriptName, Line, Message -AutoSize -Wrap | Out-String -Width 200 | Write-Output
	}
	if ($errors.Count -gt 0 -or $warnings.Count -gt 0) {
		throw "ScriptAnalyzer found $($errors.Count) errors and $($warnings.Count) warnings, build failed."
	}
	Write-Output "ScriptAnalyzer: no errors or warnings."

	# Pester
	Import-Module Pester -MinimumVersion 5.0
	$PesterConf = New-PesterConfiguration
	$PesterConf.Run.Path = Join-Path $ProjectRoot 'Tests'
	$PesterConf.Run.PassThru = $true
	$PesterConf.Run.Throw = $true
	$PesterConf.TestResult.Enabled = $true
	$PesterConf.TestResult.OutputFormat = 'NUnitXml'
	$PesterConf.TestResult.OutputPath = Join-Path $OutputRoot 'TestResults.xml'
	$TestResults = Invoke-Pester -Configuration $PesterConf
	if ($TestResults.Result -ne 'Passed' -or $TestResults.FailedCount -gt 0 -or $TestResults.FailedBlocksCount -gt 0 -or $TestResults.FailedContainersCount -gt 0) {
		throw "Pester failed: $($TestResults.FailedCount) tests, $($TestResults.FailedBlocksCount) blocks, $($TestResults.FailedContainersCount) containers failed. Build failed."
	}
}

Task Build -depends Test {
	# Stage a copy of the module; the source manifest is never modified.
	if (Test-Path $OutputModuleRoot) {
		Remove-Item -Path $OutputModuleRoot -Recurse -Force
	}
	$null = New-Item -Path $OutputModuleRoot -ItemType Directory -Force
	Copy-Item -Path (Join-Path $ModuleRoot '*') -Destination $OutputModuleRoot -Recurse -Force
	$Manifest = Join-Path $OutputModuleRoot "$ModuleName.psd1"

	Write-Output "Updating Module Manifest: $Manifest"

	# FunctionsToExport, AliasesToExport; from BuildHelpers
	Write-Output "-Functions"
	Set-ModuleFunction -Name $Manifest
	Write-Output "-Aliases"
	Set-ModuleAlias -Name $Manifest

	# Determine ref (tag or branch)
	$IsTag = $false
	$RefName = $env:BHBranchName
	if ($env:GITHUB_REF_TYPE) {
		$RefName = $env:GITHUB_REF_NAME
		$IsTag = ($env:GITHUB_REF_TYPE -eq 'tag')
	}

	# Run number
	$Build = 0
	foreach ($candidate in @($env:GITHUB_RUN_NUMBER, $env:BHBuildNumber)) {
		$parsed = 0
		if ($candidate -and [int]::TryParse($candidate, [ref]$parsed)) {
			$Build = $parsed
			break
		}
	}

	# Version
	if ($IsTag) {
		if ($RefName -notmatch '^v?(\d+)\.(\d+)(?:\.(\d+))?$') {
			throw "Tag '$RefName' does not match the expected version pattern (vMajor.Minor[.Patch])."
		}
		$patch = if ($Matches[3]) { $Matches[3] } else { $Build }
		$NewVersion = [Version]('{0}.{1}.{2}' -f $Matches[1], $Matches[2], $patch)
	} else {
		[Version]$Base = (Import-PowerShellDataFile -Path $Manifest).ModuleVersion
		$NewVersion = [Version]('{0}.{1}.{2}' -f $Base.Major, $Base.Minor, $Build)
	}
	Update-Metadata -Path $Manifest -PropertyName 'ModuleVersion' -Value $NewVersion.ToString()
	Write-Output ("-Version {0}" -f $NewVersion.ToString())

	# Prerelease
	if ($IsTag) {
		Write-Output "-Release Metadata"
		$content = Get-Content -Path $Manifest -Raw
		$content = [regex]::Replace($content, '(?m)^[ \t]*Prerelease[ \t]*=[^\r\n]*\r?\n', '')
		Set-Content -Path $Manifest -Value $content -NoNewline
	} else {
		# PSGallery: ASCII alphanumeric only, must start with a letter
		$suffix = if ($env:BHCommitHash) { $env:BHCommitHash } else { [string]$Build }
		$suffix = ($suffix -replace '[^0-9A-Za-z]', '')
		if ($suffix.Length -gt 7) { $suffix = $suffix.Substring(0, 7) }
		$Pre = "pre$suffix"
		Write-Output "-Prerelease Metadata: $Pre"
		Update-Metadata -Path $Manifest -PropertyName 'Prerelease' -Value $Pre
	}

	$null = Test-ModuleManifest -Path $Manifest -ErrorAction Stop
}

Task Publish -depends Build {
	if ([string]::IsNullOrWhiteSpace($env:NuGetApiKey)) {
		throw 'NuGetApiKey environment variable is empty; cannot publish.'
	}

	$publishParams = @{
		Path        = $OutputModuleRoot
		NuGetApiKey = $env:NuGetApiKey
		Repository  = $Repository
	}

	Publish-Module @publishParams
}
