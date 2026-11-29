#----------------------------------------------------------------------------
function fn_Get-SP2016LibraryPermission {
    <#
    .SYNOPSIS
        Reports role assignments for a SharePoint Server 2016 document library.

    .DESCRIPTION
        Returns one object per assigned principal. If the library inherits
        permissions, reads the role assignments from the site that defines them.
        Run in the SharePoint 2016 Management Shell on a farm server.

    .PARAMETER pWebUrl
        Full URL of the site or subsite that contains the library.

    .PARAMETER pLibraryTitle
        Display title of the document library.

    .EXAMPLE
        fn_Get-SP2016LibraryPermission -pWebUrl 'https://sharepoint.contoso.com/sites/Finance' -pLibraryTitle 'Documents'
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $pWebUrl,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $pLibraryTitle
    )

    $fn_IF_Assignment = Start-SPAssignment -ErrorAction Stop

    try {
        $fn_IF_Web = Get-SPWeb -Identity $pWebUrl -AssignmentCollection $fn_IF_Assignment -ErrorAction Stop
        $fn_IF_Library = $fn_IF_Web.Lists.TryGetList($pLibraryTitle)

        if ($null -eq $fn_IF_Library) {
            throw "Library '$pLibraryTitle' was not found in '$pWebUrl'."
        }

        if ($fn_IF_Library.BaseType -ne [Microsoft.SharePoint.SPBaseType]::DocumentLibrary) {
            throw "'$pLibraryTitle' is not a document library."
        }

        $fn_IF_Inherited = -not $fn_IF_Library.HasUniqueRoleAssignments
        $fn_IF_Scope = $fn_IF_Library
        $fn_IF_LibraryPath = $fn_IF_Library.RootFolder.ServerRelativeUrl
        $fn_IF_SourcePath = $fn_IF_LibraryPath

        if ($fn_IF_Inherited) {
            $fn_IF_Scope = $fn_IF_Library.FirstUniqueAncestorSecurableObject
            $fn_IF_SourcePath = $fn_IF_Scope.ServerRelativeUrl
        }

        Write-Verbose "Reading role assignments defined at '$fn_IF_SourcePath'."

        foreach ($fn_IF_RoleAssignment in $fn_IF_Scope.RoleAssignments) {
            $fn_IF_Principal = $fn_IF_RoleAssignment.Member
            $fn_IF_PrincipalType = $fn_IF_Principal.GetType().Name
            $fn_IF_LoginName = $null

            if ($fn_IF_Principal -is [Microsoft.SharePoint.SPUser]) {
                $fn_IF_LoginName = $fn_IF_Principal.LoginName
                if ($fn_IF_Principal.IsDomainGroup) {
                    $fn_IF_PrincipalType = 'DomainGroup'
                }
            }

            $fn_IF_PermissionLevels = foreach ($fn_IF_Role in $fn_IF_RoleAssignment.RoleDefinitionBindings) {
                $fn_IF_Role.Name
            }

            [pscustomobject]@{
                SiteUrl          = $fn_IF_Web.Url
                Library          = $fn_IF_Library.Title
                LibraryPath      = $fn_IF_LibraryPath
                Inherited        = $fn_IF_Inherited
                PermissionSource = $fn_IF_SourcePath
                Principal        = $fn_IF_Principal.Name
                PrincipalType    = $fn_IF_PrincipalType
                LoginName        = $fn_IF_LoginName
                PermissionLevels = $fn_IF_PermissionLevels -join ', '
            }
        }
    }
    finally {
        Stop-SPAssignment -AssignmentCollection $fn_IF_Assignment
    }
}
#----------------------------------------------------------------------------

