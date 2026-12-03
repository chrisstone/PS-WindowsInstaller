<#
.SYNOPSIS
  Sets one or more properties of a Windows Installer Session.

.DESCRIPTION
  The function Set-WindowsInstallerSessionProperty sets the value of a property in a Windows Installer Session.
  Use PropertyName and PropertyValue to set a single property, or Properties to set several from a hashtable.

.PARAMETER Session
  The Windows Installer Session COM object.

.PARAMETER PropertyName
  The name of the property to set (parameter set 'Single').

.PARAMETER PropertyValue
  The value to set the property to (parameter set 'Single'). May be an empty string.

.PARAMETER Properties
  A hashtable of properties to set (parameter set 'Hashtable'). Keys are property names, values are property values.

.EXAMPLE
  Set-WindowsInstallerSessionProperty -Session $Session -PropertyName "ProductName" -PropertyValue "NewProductName"

.EXAMPLE
  $properties = @{
      "INSTALLDIR" = "C:\Program Files"
      "ALLUSERS" = "1"
  }
  Set-WindowsInstallerSessionProperty -Session $session -Properties $properties
#>
function Set-WindowsInstallerSessionProperty {
	[CmdletBinding(SupportsShouldProcess = $true, DefaultParameterSetName = 'Single')]
	param (
		[Parameter(Mandatory = $true, ValueFromPipeline = $true)]
		[System.__ComObject]    $Session,

		[Parameter(Mandatory = $true, ParameterSetName = 'Single')]
		[ValidateNotNullOrEmpty()]
		[Alias("Name")]
		[string]                $PropertyName,

		[Parameter(Mandatory = $true, ParameterSetName = 'Single')]
		[AllowEmptyString()]
		[Alias("Value")]
		[string]                $PropertyValue,

		[Parameter(Mandatory = $true, ParameterSetName = 'Hashtable')]
		[hashtable]             $Properties
	)

	Process {
		if ($PSCmdlet.ParameterSetName -eq 'Hashtable') {
			foreach ($key in $Properties.Keys) {
				if ($PSCmdlet.ShouldProcess("Session property '$key'", "Set value to '$($Properties[$key])'")) {
					Invoke-WindowsInstallerComMember -InputObject $Session -Name 'Property' -MemberType SetProperty -ArgumentList @([string]$key, [string]$Properties[$key])
				}
			}
		} else {
			if ($PSCmdlet.ShouldProcess("Session property '$PropertyName'", "Set value to '$PropertyValue'")) {
				Invoke-WindowsInstallerComMember -InputObject $Session -Name 'Property' -MemberType SetProperty -ArgumentList @($PropertyName, $PropertyValue)
			}
		}
	}
}
