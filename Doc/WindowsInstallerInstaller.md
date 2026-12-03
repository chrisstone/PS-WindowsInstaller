# WindowsInstaller.Installer — Implementation Plan

Plan for wrapping the members of the `WindowsInstaller.Installer` COM object
([reference](https://learn.microsoft.com/en-us/windows/win32/msi/installer-object)).

Member names were checked against the live object on Windows Installer 5.0. Five of the names
originally listed here are not members of the automation interface; see [Omitted](#omitted).

## Table of Contents

- [Conventions](#conventions)
- [Methods](#methods)
- [Properties](#properties)
- [Omitted](#omitted)
- [Suggested Order](#suggested-order)

**Table 1: Methods**

| Method | Description | Cmdlet | Implementation State |
|---|---|---|---|
| [`AddSource`](#addsource) | Adds a network source to the source list of a product | `Add-WindowsInstallerInstallerSource` | Unimplemented |
| [`ApplyPatch`](#applypatch) | Applies a patch | `Install-WindowsInstallerInstallerPatch` | Unimplemented |
| [`ConfigureProduct`](#configureproduct) | Installs or uninstalls an already-known product | `Set-WindowsInstallerInstallerProduct` | Implemented, needs fixes |
| [`CreateRecord`](#createrecord) | Creates a new record object | `New-WindowsInstallerRecord` | Unimplemented |
| [`EnableLog`](#enablelog) | Enables Windows Installer logging | `Set-WindowsInstallerInstallerLog` | Implemented, needs fixes |
| [`InstallProduct`](#installproduct) | Installs or uninstalls a product from a package | `Install-WindowsInstallerInstallerProduct` | Implemented, needs fixes |
| [`ReinstallProduct`](#reinstallproduct) | Reinstalls (repairs) a product | `Repair-WindowsInstallerInstallerProduct` | Implemented, needs fixes |

**Table 2: Properties**

| Property | Description | Cmdlet | Implementation State |
|---|---|---|---|
| [`ComponentClients`](#componentclients) | Product codes of the products that installed a component | `Get-WindowsInstallerInstallerComponentClient` | Unimplemented |
| [`ProductInfo`](#productinfo) | Returns product data | `Get-WindowsInstallerInstallerProductInfo` | Implemented, needs fixes |
| [`ProductState`](#productstate) | Returns the installed state of a product | `Get-WindowsInstallerInstallerProductState` | Implemented, needs fixes |
| [`ProductsEx`](#productsex) | Enumerates products for a given user and install context | `Get-WindowsInstallerInstallerProductEx` | Unimplemented |
| [`RelatedProducts`](#relatedproducts) | Product codes sharing an upgrade code | `Get-WindowsInstallerInstallerRelatedProduct` | Implemented, needs fixes |
| [`UILevel`](#uilevel) | Sets or retrieves the user interface level | `Get-`/`Set-WindowsInstallerInstallerUILevel` | Implemented, needs fixes |

## Conventions

Every cmdlet in this plan follows the pattern the existing functions already use:

- **Naming**: `<Verb>-WindowsInstallerInstaller<Noun>`, one function per file in
  `PS-WindowsInstaller/Public/`, file name equal to function name, approved verb.
  `Tests/Module.Tests.ps1` enforces the last two.
- **Invocation**: `$Installer.GetType().InvokeMember(<Name>, <BindingFlags>, $null, $Installer, <args>)`.
- **`-Installer`**: optional `[System.__ComObject]`, defaulting to a new `WindowsInstaller.Installer`.
  Release it in `end {}` only when the caller did not supply it.
- **Product codes**: `[ValidatePattern]` with the GUID regex used elsewhere, `ValueFromPipeline`.
- **State changes**: `SupportsShouldProcess`, with the COM call inside `ShouldProcess`.
- **Enums**: typed parameters from `MSI.*`; new enums go in `PS-WindowsInstaller/Private/MSI.enum.ps1`.
- **Export**: `Export-ModuleMember -Function <exact function name>` at the bottom of the file.
- **Tests**: `Tests/Public/<Function>.Tests.ps1`. Read-only cmdlets run against the real object;
  state-changing cmdlets are tested with `-WhatIf` and parameter validation only.

## Methods

### AddSource

`Installer.AddSource(Product, User, Source)`

1. Create `Add-WindowsInstallerInstallerSource` with `-ProductCode`, `-Source` and optional `-User`.
2. An empty `-User` targets the per-machine installation; document that this needs elevation.
3. Validate `-Source` as a syntactically valid path only. Do not require it to be reachable.
4. Wrap in `ShouldProcess`.
5. Tests: parameter validation and `-WhatIf`.

### ApplyPatch

`Installer.ApplyPatch(PatchPackage, InstallPackage, InstallType, CommandLine)`

1. Add `msiInstallTypeSingleInstance = 2` to `MSI.MsiInstallType`.
2. Create `Install-WindowsInstallerInstallerPatch` with `-PatchPath` (existing `.msp`),
   optional `-InstallPackage`, `-InstallType` (default `msiInstallTypeDefault`) and `-PropertyValues`.
3. Pass an empty `InstallPackage` through, meaning "every product the patch applies to".
4. With `msiInstallTypeSingleInstance`, validate `-InstallPackage` as a product code.
5. Wrap in `ShouldProcess`.
6. Tests: parameter validation and `-WhatIf`.

### ConfigureProduct

`Installer.ConfigureProduct(Product, InstallLevel, InstallState)` — implemented as
`Set-WindowsInstallerInstallerProduct`.

1. Replace `[ValidateNotNullOrEmpty()]` on `-ProductCode` with the standard GUID pattern.
2. Rewrite the help block: it still names `Invoke-ProductConfiguration`, and its pipeline example
   cannot bind `-InstallState`.
3. Replace the commented-out test, which calls a function name that no longer exists.

### CreateRecord

`Installer.CreateRecord(Count)` — returns a `Record` object.

1. Create `New-WindowsInstallerRecord` (named like the other `Open-`/`New-` object factories)
   with `-FieldCount` (0–65535).
2. Add optional `-Values [string[]]`: infer the field count and set `StringData(1..n)`.
3. Return the COM object; the caller releases it with `Remove-WindowsInstallerObject`.
4. Tests: `FieldCount` round-trips, and `-Values` populates the fields in order.

### EnableLog

`Installer.EnableLog(LogMode, LogFile)` — implemented as `Set-WindowsInstallerInstallerLog`.

1. Add `[AllowEmptyString()]` to `-LogMode` and `-LogFile`. Both are mandatory strings, so the
   documented "disable logging" call with empty strings is rejected today.
2. Consider a `-Disable` switch as the explicit way to turn logging off.
3. Make `-Installer` optional, in line with the other cmdlets.
4. Tests: validation of log mode strings, the disable path, and `-WhatIf`.

### InstallProduct

`Installer.InstallProduct(PackagePath, PropertyValues)` — implemented as
`Install-WindowsInstallerInstallerProduct`.

1. `-PropertyValues` is `[string[]]` but the method takes one string: join with spaces before the call.
2. Fix the `-PackagePath` validation: `Get-Item` throws on a missing file. Use `Test-Path -PathType Leaf`.
3. Add `SupportsShouldProcess`.
4. Tests: parameter validation and `-WhatIf`.

### ReinstallProduct

`Installer.ReinstallProduct(Product, ReinstallMode)` — implemented as
`Reinstall-WindowsInstallerInstallerProduct`.

1. Rename to `Repair-WindowsInstallerInstallerProduct`. `Reinstall` is not an approved verb, so the
   module test fails today.
2. Remove the empty `[ValidateSetAttribute()]` and the `$null` default on the enum parameter.
   Make `-ReinstallMode` mandatory, or give it a sensible default such as the `omus` equivalent.
3. Mark `MSI.MsiReinstallMode` as `[Flags]` so modes can be combined.
4. Correct the help example: `-ReinstallMode omus` is command-line syntax and does not bind to the enum.
5. Add `SupportsShouldProcess`.
6. Tests: parameter validation and `-WhatIf`.

## Properties

### ComponentClients

`Installer.ComponentClients(Component)` — returns a `StringList` of product codes.

1. Create `Get-WindowsInstallerInstallerComponentClient` with `-ComponentCode` (GUID pattern, pipeline).
2. Return `[string[]]`.
3. Tests: validation, and a round trip using a component code found on the test machine.

### ProductInfo

`Installer.ProductInfo(Product, Attribute)` — implemented as `Get-WindowsInstallerInstallerProductInfo`.

1. Downgrade the per-attribute `Write-Warning` to `Write-Verbose`; advertised products lack several
   attributes and the warnings drown the output.
2. Decide whether to return `[pscustomobject]` instead of a hashtable. It formats and pipes better,
   but it is a breaking change.
3. Fix the help examples, whose GUIDs fail the cmdlet's own validation.
4. Replace the commented-out test.

### ProductState

`Installer.ProductState(Product)` — implemented as `Get-WindowsInstallerInstallerProductState`.

1. Cast the result to `[MSI.MsiInstallState]` and update `[OutputType]`.
2. `msiInstallStateAdvertised` and `msiInstallStateRemoved` share the value 1; note in the help
   that 1 means "advertised" here.
3. Fix the help block, which names `Get-WindowsInstallerProductState` and describes an array parameter.
4. Replace the commented-out test.

### ProductsEx

`Installer.ProductsEx(Product, UserSid, Contexts)` — returns a list of `Product` objects.

1. Add an `MSI.MsiInstallContext` flags enum: `UserManaged = 1`, `UserUnmanaged = 2`, `Machine = 4`, `All = 7`.
2. Create `Get-WindowsInstallerInstallerProductEx` with optional `-ProductCode` (empty = all),
   `-UserSid` (empty = current user, `S-1-1-0` = all users) and `-Context` (default `All`).
3. Emit one `[pscustomobject]` per product with `ProductCode`, `UserSid`, `Context` and `State`,
   and release each `Product` COM object after reading it.
4. Document that enumerating other users requires elevation.
5. Later: expose the `Product` object's `InstallProperty` and `SourceListInfo`. The latter is the
   supported way to read the last-used source.
6. Tests: default call returns objects with the four properties; every `ProductCode` matches the GUID pattern.

### RelatedProducts

`Installer.RelatedProducts(UpgradeCode)` — implemented as `Get-WindowsInstallerInstallerRelatedProduct`.

1. Rename the file to `Get-WindowsInstallerInstallerRelatedProduct.ps1`; it is currently plural and
   fails the file-name module test.
2. Fix the help block, which documents `-UpgradeCodes` (plural, array).
3. Add a test.

### UILevel

`Installer.UILevel` (read/write) — implemented as `Get-`/`Set-WindowsInstallerInstallerUILevel`.

1. Fix the export in the `Get-` file: it exports `Get-InstallerUILevel`, so the real function is
   never exported.
2. Return `[MSI.MsiUILevel]` from `Get-` and update `[OutputType]`.
3. Mark `MSI.MsiUILevel` as `[Flags]`, or document how to combine a base level with the modifier
   values (`HideCancel`, `ProgressOnly`, `EndDialog`).
4. Fix both help blocks, which name `Get-`/`Set-InstallerUILevel`.
5. Tests: set, read back, restore.

## Omitted

| Member | Reason |
|---|---|
| `RepairProduct` | Not a member of the Installer object. Repair is `ReinstallProduct`. |
| `SetExternalUI` | Not a member of the Installer object. It is a C API (`MsiSetExternalUI`) that needs a native callback. |
| `ClientsEx` | Not a member of the Installer object. `ComponentClients` covers the use case. |
| `LastUsedSource` | Not a member of the Installer object. Reachable through `ProductsEx` (`SourceListInfo`). |
| `Qualifiers` | Real name is `ComponentQualifiers`. Qualified components are rare and only useful with `ProvideQualifiedComponent`. |
| `ProvideComponent` | Returns a component path and may trigger an install-on-demand as a side effect. Meant for applications resolving their own components, not for administration. |
| `AdvertiseProduct` | Advertisement is a legacy Group Policy deployment scenario. `InstallProduct` with `ADVERTISE` properties covers the remainder. |
| `PatchFiles` | Lists the files a patch would update. Too narrow to justify a cmdlet. |

## Suggested Order

1. Fixes that make existing cmdlets work or pass the module test: `UILevel` export,
   `ReinstallProduct` rename, `RelatedProducts` file name, `EnableLog` empty strings,
   `InstallProduct` property string.
2. Remaining fixes and tests for the implemented members.
3. `ProductsEx`, then `ComponentClients`.
4. `CreateRecord`.
5. `ApplyPatch`, then `AddSource`.
