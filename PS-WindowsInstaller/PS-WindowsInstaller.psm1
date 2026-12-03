$ModuleHome = $PSScriptRoot

# Private first (enums and helpers are needed by Public functions), then Public.
$Private = @(Get-ChildItem -Path (Join-Path $ModuleHome 'Private') -Filter '*.ps1' -File -ErrorAction SilentlyContinue)
$Public = @(Get-ChildItem -Path (Join-Path $ModuleHome 'Public') -Filter '*.ps1' -File -ErrorAction SilentlyContinue)

foreach ($ModFile in @($Private + $Public)) {
	try {
		. $ModFile.FullName
	} catch {
		throw "Failed to load '$($ModFile.FullName)': $_"
	}
}

# Only functions in Public\ are exported; each file is named after its function.
Export-ModuleMember -Function $Public.BaseName -Alias 'Reinstall-WindowsInstallerInstallerProduct'
