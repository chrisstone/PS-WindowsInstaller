<#
.SYNOPSIS
Invokes a method or property on a Windows Installer COM object.

.DESCRIPTION
Private helper that wraps Type.InvokeMember for the late-bound Windows Installer automation objects.
Every public function routes COM calls through here so that:
  * PSObject-wrapped arguments are unwrapped (IDispatch rejects them with DISP_E_TYPEMISMATCH),
  * enum arguments are passed as their underlying integer value,
  * tests can Mock a single seam (Mock -ModuleName PS-WindowsInstaller Invoke-WindowsInstallerComMember).

.PARAMETER InputObject
The COM object to act on.

.PARAMETER Name
The method or property name.

.PARAMETER MemberType
Method (default), GetProperty, or SetProperty.

.PARAMETER ArgumentList
Arguments for the member. For SetProperty the last argument is the value being assigned.

.EXAMPLE
Invoke-WindowsInstallerComMember -InputObject $Installer -Name 'ProductState' -MemberType GetProperty -ArgumentList $ProductCode
#>
function Invoke-WindowsInstallerComMember {
	[CmdletBinding()]
	param (
		[Parameter(Mandatory = $true)]
		[System.__ComObject]	$InputObject,

		[Parameter(Mandatory = $true)]
		[string]				$Name,

		[Parameter(Mandatory = $false)]
		[ValidateSet('Method', 'GetProperty', 'SetProperty')]
		[string]				$MemberType = 'Method',

		[Parameter(Mandatory = $false)]
		[AllowNull()]
		[AllowEmptyCollection()]
		[object[]]				$ArgumentList = @()
	)

	$Flags = switch ($MemberType) {
		'Method' { [System.Reflection.BindingFlags]::InvokeMethod }
		'GetProperty' { [System.Reflection.BindingFlags]::GetProperty }
		'SetProperty' { [System.Reflection.BindingFlags]::SetProperty }
	}

	$ComArgs = [System.Collections.Generic.List[object]]::new()
	foreach ($Arg in @($ArgumentList)) {
		if ($null -eq $Arg) {
			$ComArgs.Add($null)
			continue
		}
		$Base = $Arg.PSObject.BaseObject
		if ($Base -is [System.Enum]) {
			$Base = [int]$Base
		}
		$ComArgs.Add($Base)
	}

	$InputObject.GetType().InvokeMember($Name, $Flags, $null, $InputObject, $ComArgs.ToArray())
}
