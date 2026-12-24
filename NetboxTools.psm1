if ($PSVersionTable.PSVersion -ge 6.0.0.0) {
    $PSDefaultParameterValues = @{
        'Invoke-RestMethod:AllowInsecureRedirect' = $true
    }
}

function Connect-Netbox {
    param (
        # Parameter help description
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [string]$NetboxUrl,

        [Parameter(
            Mandatory = $true,
            Position = 1
        )]
        [string]$Token
    )

    $Global:NbxUrl = $NetboxUrl
    $Global:NbxToken = $Token
    $Global:NbxGetHeaders = @{
        Authorization = "Bearer $Token"
        Accept = "application/json; indent=4; charset=utf-8"
    }

    $Global:NbxPostHeaders = @{
        Authorization = "Bearer $Token"
        'Content-Type' = 'application/json'
    }

}

#region Helpers
function Test-NetboxConnection {
    [CmdletBinding()]
    param ()

    if (!$Global:NbxUrl -or !$Global:NbxPostHeaders -or !$Global:NbxGetHeaders) {
        Write-Warning "Netbox connection parameters are not set. Please use Connect-Netbox first."
        return
    }
    try {
        [void](Invoke-RestMethod -Uri "$NbxUrl/api/users/users/" -Method Get -Headers $NbxGetHeaders)
    }
    catch {
        throw
    }
}


function Get-NetboxObject {
    # For cyrillic decoding
    [CmdletBinding()]
    param (
        # Object URL
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [Alias('URL')]
        [string]$Uri,

        # Headers
        [Parameter(
            Mandatory = $false
        )]
        [hashtable]$Headers = $NbxGetHeaders
    )

    Test-NetboxConnection
    return (
        [System.IO.StreamReader]::new(
            (Invoke-WebRequest -Uri $Uri -Method Get -Headers $Headers -UseBasicParsing).RawContentStream,
            [System.Text.Encoding]::UTF8
        )
    ).ReadToEnd() | ConvertFrom-Json
}

function Set-NetboxObject {
    # For cyrillic decoding
    [CmdletBinding()]
    param (
        # Object URL
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [Alias('URL')]
        [string]$Uri,

        [Parameter(
            Mandatory = $true,
            Position = 1
        )]
        [ValidateSet('Post','Patch')]
        [string]$Method,

        [Parameter(
            Mandatory = $true,
            Position = 2
        )]
        [psobject]$Body,

        # Headers
        [Parameter(
            Mandatory = $false
        )]
        [hashtable]$Headers = $NbxPostHeaders
    )

    Test-NetboxConnection

    if ($Body -is [hashtable]) {
        $Body = $Body | ConvertTo-Json -Depth 5
    }
    elseif ($Body -is [string]) {}
    else {
        throw 'Unsupported body type: must be string or hashtable.'
    }

    [void](Invoke-RestMethod -Method $Method -Uri $Uri -Headers $Headers -Body ([System.Text.Encoding]::UTF8.GetBytes($Body)))
    return
}

#endregion

#region Get
function Get-NbxInterface {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [string]$DeviceName,

        [Parameter(
            Mandatory = $false,
            Position = 1
        )]
        [string]$InterfaceName

    )

    $RequestUrl = "$Global:NbxUrl/api/dcim/interfaces/?limit=1000&device=$DeviceName"
    if ($InterfaceName) {
        $RequestUrl += "&name=$InterfaceName"
    }
    Write-Verbose "GET $RequestUrl"
    return (Get-NetboxObject -Uri $RequestUrl).results

}


function Get-NbxDevice {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $false,
            Position = 0
        )]
        [string]$DeviceName
    )

    Test-NetboxConnection
    $RequestUrl = "$Global:NbxUrl/api/dcim/devices/?limit=1000"
    if ($DeviceName) {
        $RequestUrl += "&name=$DeviceName"
    }
    Write-Verbose "GET $RequestUrl"
    return (Get-NetboxObject -Url).results

}

function Get-NbxDeviceType {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $false,
            Position = 0
        )]
        [string]$Model
    )

    Test-NetboxConnection
    $RequestUrl = "$Global:NbxUrl/api/dcim/device-types/?limit=1000"
    if ($Model) {
        $RequestUrl += "&model=$Model"
    }
    Write-Verbose "GET $RequestUrl"
    return (Get-NetboxObject -Uri $RequestUrl).results

}

function Get-NbxDeviceRole {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $false,
            Position = 0
        )]
        [string]$RoleName
    )

    Test-NetboxConnection
    $RequestUrl = "$Global:NbxUrl/api/dcim/device-roles/?limit=1000"
    if ($RoleName) {
        $RequestUrl += "&name=$RoleName"
    }
    Write-Verbose "GET $RequestUrl"
    return (Get-NetboxObject -Uri $RequestUrl).results

}


function Get-NbxSite {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $false,
            Position = 0
        )]
        [string]$SiteName
    )

    $RequestUrl = "$Global:NbxUrl/api/dcim/sites/?limit=1000"
    if ($SiteName) {
        $RequestUrl += "&name=$SiteName"
    }
    Write-Verbose "GET $RequestUrl"
    return (Get-NetboxObject -Uri $RequestUrl).results
}

function Get-NbxVirtualChassis {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $false,
            Position = 0
        )]
        [string]$Name
    )

    Test-NetboxConnection
    $RequestUrl = "$Global:NbxUrl/api/dcim/virtual-chassis/?limit=1000"
    if ($Name) {
        $RequestUrl += "&name=$Name"
    }
    Write-Verbose "GET $RequestUrl"
    return (Get-NetboxObject -Uri $RequestUrl).results
}


function Get-NbxVlan {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $false,
            Position = 0
        )]
        [string]$VlanId,

        [Parameter(
            Mandatory = $false,
            Position = 1
        )]
        [string]$SiteName
    )

    $RequestUrl = "$NbxUrl/api/ipam/vlans/?limit=1000"
    if ($VlanId) {
        $RequestUrl += "&vid=$VlanId"
    }
    if ($SiteName) {
        $RequestUrl += "&site_id=$((Get-NbxSite -SiteName $SiteName).id)"
    }
    Write-Verbose "GET $RequestUrl"
    return (Get-NetboxObject -Uri $RequestUrl).results
}

function Get-NbxPrefix {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $false,
            Position = 0
        )]
        [string]$CIDR
    )

    Test-NetboxConnection
    $RequestUrl = "$NbxUrl/api/ipam/prefixes/?limit=1000"
    if ($CIDR) {
        $RequestUrl += "&prefix=$($CIDR.Replace('/','%2F'))"
    }
    Write-Verbose $RequestUrl
    return (Get-NetboxObject -Uri $RequestUrl).results
}

function Get-NbxVlanGroup {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $false,
            Position = 0
        )]
        [string]$Name,

        [Parameter(
            Mandatory = $false
        )]
        [string]$SiteName
    )

    Test-NetboxConnection
    $RequestUrl = "$NbxUrl/api/ipam/vlan-groups/?limit=1000"
    if ($Name) {
        $RequestUrl += "&name=$Name"
    }
    if ($SiteName) {
        $RequestUrl += "&site=$((Get-NbxSite -SiteName $SiteName).id)"
    }
    Write-Verbose "GET $RequestUrl"
    return (Get-NetboxObject -Uri $RequestUrl).results
}

function Get-NbxIPAddress {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $false,
            Position = 0
        )]
        [string]$IPAddress,

        [Parameter(
            Mandatory = $false
        )]
        [string]$Prefix
    )

    Test-NetboxConnection
    $RequestUrl = "$Global:NbxUrl/api/ipam/ip-addresses/?limit=1000"

    if ($IPAddress) {
        $RequestUrl += "&address=$IPAddress"
    }
    if ($Prefix) {
        $RequestUrl += "&parent=$($Prefix.Replace('/','%2F'))"
    }
    Write-Verbose "GET $RequestUrl"
    return (Get-NetboxObject -Uri $RequestUrl).results

}


function Get-NbxFhrpGroup {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $false,
            Position = 0
        )]
        [string]$IPAddress,

        [int]$GroupId,
        [string]$Name
    )



    Test-NetboxConnection
    $RequestUrl = "$Global:NbxUrl/api/ipam/fhrp-groups/?limit=1000"

    if ($IPAddress) {
        $RequestUrl += "&related_ip=$((Get-NbxIPAddress -IPAddress $IPAddress).id)"
    }
    if ($GroupId) {
        $RequestUrl += "&group_id=$GroupId"
    }
    if ($Name) {
        $RequestUrl += "&name=$Name"
    }

    Write-Verbose "GET $RequestUrl"
    return (Get-NetboxObject -Uri $RequestUrl).results

}


function Get-NbxIpamRole {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $false,
            Position = 0
        )]
        [string]$Name
    )

    Test-NetboxConnection
    $RequestUrl = "$Global:NbxUrl/api/ipam/roles/?limit=1000"
    if ($Name) {
        $RequestUrl += "&name=$Name"
    }
    Write-Verbose "GET $RequestUrl"
    return (Get-NetboxObject -Uri $RequestUrl).results

}


#endregion

#region New
function New-NbxDevice {
    [CmdletBinding()]
    [CmdletBinding()]
    param (
        # Device name
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [string]$DeviceName,

        # Serial nubber
        [Parameter(
            Mandatory = $false,
            Position = 1
        )]
        [string]$SerialNumber,

        # Model
        [Parameter(
            Mandatory = $true,
            Position = 2
        )]
        [string]$Model,

        # SiteName
        [Parameter(
            Mandatory = $true,
            Position = 3
        )]
        [string]$SiteName,

        # SiteName
        [Parameter(
            Mandatory = $true,
            Position = 4
        )]
        [string]$RoleName,

        [Parameter(
            Mandatory = $true,
            Position = 5
        )]
        [ValidateSet('radius', 'local', 'tacacs', 'none')]
        [string]$AuthMechanism

    )


    $Device = Get-NbxDevice $DeviceName
    if ($Device) {
        Write-Warning "Device $DeviceName exists in netbox with s/n: $($Device.serial)."
        return $Device
    }

    $DeviceType = Get-NbxDeviceType -Model $Model
    $DeviceRole = Get-NbxDeviceRole -RoleName $RoleName
    $DeviceSite = Get-NbxSite -SiteName $SiteName

    Set-NetboxObject -Method Post -Uri "$Global:NbxUrl/api/dcim/devices/"-Body @{
        name = $DeviceName
        device_type = $DeviceType.id
        serial = $SerialNumber
        site = $DeviceSite.id
        role = $DeviceRole.id
        custom_fields = @{
            auth_mechanism = $AuthMechanism
        }
    }
    $Device = Get-NbxDevice -DeviceName $DeviceName
    return $Device
}


function New-NbxInterface {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [string]$DeviceName,

        [Parameter(
            Mandatory = $true,
            Position = 1
        )]
        [string]$InterfaceName,

        [Parameter(
            Mandatory = $true,
            Position = 2
        )]
        [ValidateSet(
            "virtual",
            "bridge",
            "lag",
            "100base-fx",
            "100base-lfx",
            "100base-tx",
            "100base-t1",
            "1000base-t",
            "1000base-sx",
            "1000base-lx",
            "1000base-tx",
            "2.5gbase-t",
            "5gbase-t",
            "10gbase-t",
            "10gbase-cx4",
            "100base-x-sfp",
            "1000base-x-gbic",
            "1000base-x-sfp",
            "10gbase-x-sfpp",
            "10gbase-x-xfp",
            "10gbase-x-xenpak",
            "10gbase-x-x2",
            "25gbase-x-sfp28",
            "50gbase-x-sfp56",
            "40gbase-x-qsfpp",
            "50gbase-x-sfp28",
            "100gbase-x-cfp",
            "100gbase-x-cfp2",
            "200gbase-x-cfp2",
            "400gbase-x-cfp2",
            "100gbase-x-cfp4",
            "100gbase-x-cxp",
            "100gbase-x-cpak",
            "100gbase-x-dsfp",
            "100gbase-x-sfpdd",
            "100gbase-x-qsfp28",
            "100gbase-x-qsfpdd",
            "200gbase-x-qsfp56",
            "200gbase-x-qsfpdd",
            "400gbase-x-qsfp112",
            "400gbase-x-qsfpdd",
            "400gbase-x-osfp",
            "400gbase-x-osfp-rhs",
            "400gbase-x-cdfp",
            "400gbase-x-cfp8",
            "800gbase-x-qsfpdd",
            "800gbase-x-osfp",
            "1000base-kx",
            "2.5gbase-kx",
            "5gbase-kr",
            "10gbase-kr",
            "10gbase-kx4",
            "25gbase-kr",
            "40gbase-kr4",
            "50gbase-kr",
            "100gbase-kp4",
            "100gbase-kr2",
            "100gbase-kr4",
            "ieee802.11a",
            "ieee802.11g",
            "ieee802.11n",
            "ieee802.11ac",
            "ieee802.11ad",
            "ieee802.11ax",
            "ieee802.11ay",
            "ieee802.11be",
            "ieee802.15.1",
            "ieee802.15.4",
            "other-wireless",
            "gsm",
            "cdma",
            "lte",
            "4g",
            "5g",
            "sonet-oc3",
            "sonet-oc12",
            "sonet-oc48",
            "sonet-oc192",
            "sonet-oc768",
            "sonet-oc1920",
            "sonet-oc3840",
            "1gfc-sfp",
            "2gfc-sfp",
            "4gfc-sfp",
            "8gfc-sfpp",
            "16gfc-sfpp",
            "32gfc-sfp28",
            "32gfc-sfpp",
            "64gfc-qsfpp",
            "64gfc-sfpdd",
            "64gfc-sfpp",
            "128gfc-qsfp28",
            "infiniband-sdr",
            "infiniband-ddr",
            "infiniband-qdr",
            "infiniband-fdr10",
            "infiniband-fdr",
            "infiniband-edr",
            "infiniband-hdr",
            "infiniband-ndr",
            "infiniband-xdr",
            "t1",
            "e1",
            "t3",
            "e3",
            "xdsl",
            "docsis",
            "moca",
            "bpon",
            "epon",
            "10g-epon",
            "gpon",
            "xg-pon",
            "xgs-pon",
            "ng-pon2",
            "25g-pon",
            "50g-pon",
            "cisco-stackwise",
            "cisco-stackwise-plus",
            "cisco-flexstack",
            "cisco-flexstack-plus",
            "cisco-stackwise-80",
            "cisco-stackwise-160",
            "cisco-stackwise-320",
            "cisco-stackwise-480",
            "cisco-stackwise-1t",
            "juniper-vcp",
            "extreme-summitstack",
            "extreme-summitstack-128",
            "extreme-summitstack-256",
            "extreme-summitstack-512",
            "other"
        )]
        [string]$InterfaceType
    )
    Test-NetboxConnection

    $Interface = Get-NbxInterface -DeviceName $DeviceName | Where-Object { $PSItem.name -eq $InterfaceName }
    if ($Interface) {
        Write-Warning "Interface '$InterfaceName' already exists on device '$DeviceName'."
        return
    }

    $Device = Get-NbxDevice -DeviceName $DeviceName

    if (!$Device) {
        Write-Error "Device '$DeviceName' not found."
        return
    }


    Set-NetboxObject -Method Post -Uri "$Global:NbxUrl/api/dcim/interfaces/" -Body @{
        name = $InterfaceName
        device = $Device[0].id
        type = $InterfaceType
    }
    Get-NbxInterface -DeviceName $DeviceName | Where-Object { $PSItem.name -eq $InterfaceName }
}

function New-NbxIPAddress {
    [CmdletBinding(
        DefaultParameterSetName = 'Device'
    )]
    param (
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [string]$IPAddress,

        [Parameter(
            Mandatory = $false,
            Position = 1
        )]
        [string]$DNSName,

        [Parameter(
            Mandatory = $false
        )]
        [string]$Description,

        [Parameter(
            Mandatory = $false
        )]
        [ValidateSet(
            'active',
            'reserved',
            'deprecated',
            'dhcp',
            'slaac'
        )]
        [string]$Status = 'active',

        [Parameter(
            Mandatory = $false,
            ParameterSetName = 'Device',
            Position = 2
        )]
        [string]$DeviceName,

        [Parameter(
            Mandatory = $false,
            ParameterSetName = 'Device',
            Position = 3
        )]
        [string]$InterfaceName,

        [Parameter(
            Mandatory = $false,
            ParameterSetName = 'FHRP',
            Position = 2
        )]
        [string]$FhrpName,

        [Parameter(
            Mandatory = $false
        )]
        [hashtable]$CustomFields,

        [switch]$Force
    )
    Test-NetboxConnection

    try {
        $IPAddr = [ipaddress]$IPAddress.Split('/')[0]
    }
    catch {
        throw
    }

    [int]$IPMask = $IPAddress.Split('/')[1]
    if (!$IPMask) {
        throw "IP address mask is not specified in '$IPAddress'."
    }
    if (($IPMask -lt 0) -or ($IPMask -gt 32)) {
        throw "IP address mask '$IPMask' is out of valid range"
    }

    $NbxIPAddress = Get-NbxIPAddress -IPAddress $IPAddr
    if ($NbxIPAddress) {
        Write-Warning "IP address '$IPAddress' already exists in Netbox. "
        if (!$Force) {
            return $NbxIPAddress
        }
    }

    $CreateRequest = @{
        address = $IPAddress
        dns_name = $DNSName
        status = $Status
        description = $Description
        custom_fields = $CustomFields
    }

    if (!($DeviceName -and $InterfaceName) -and ($DeviceName -or $InterfaceName)) {
        throw "Both DeviceName and InterfaceName parameters must be specified or not at all."
    }

    if ($DeviceName -and $InterfaceName) {
        $Device = Get-NbxDevice -DeviceName $DeviceName
        if (!$Device) {
            throw "Device '$DeviceName' not found."
        }

        $Interface = Get-NbxInterface -DeviceName $DeviceName | Where-Object { $PSItem.name -eq $InterfaceName }
        if (!$Interface) {
            throw "Interface '$InterfaceName' not found on device '$DeviceName'."
        }

        $CreateRequest.assigned_object_type = "dcim.interface"
        $CreateRequest.assigned_object_id = $Interface.id
    }

    elseif ($FhrpName) {
        $FhrpGroup = Get-NbxFhrpGroup -Name $FhrpName
        if (!$FhrpGroup) {
            throw "FHRP group '$FhrpName' not found."
        }
        $CreateRequest.assigned_object_type = "ipam.fhrpgroup"
        $CreateRequest.assigned_object_id = $FhrpGroup.id
    }

    if (!$NbxIPAddress) {
        Write-Verbose "POST`n$($CreateRequest | ConvertTo-Json -Depth 5)"
        Set-NetboxObject -Method Post -Uri "$Global:NbxUrl/api/ipam/ip-addresses/" -Body $CreateRequest
    }
    else {
        Write-Verbose "PATCH`n$($CreateRequest | ConvertTo-Json -Depth 5)"
        Set-NetboxObject -Method Patch -Uri "$Global:NbxUrl/api/ipam/ip-addresses/$($NbxIPAddress.id)/" -Body $CreateRequest
    }
    $NbxIPAddress = Get-NbxIPAddress -IPAddress $IPAddress
    return $NbxIPAddress

}

function New-NbxFhrpGroup {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [ValidateSet(
            'vrrp2',
            'vrrp3',
            'carp',
            'clusterxl',
            "hsrp",
            "glbp",
            "other"
        )]
        [string]$Protocol,

        [Parameter(
            Mandatory = $true,
            Position = 1
        )]
        [ValidateRange(0,32767)]
        [int]$GroupId,

        [Parameter(
            Mandatory = $true,
            Position = 2
        )]
        [string]$Name,

        [Parameter(
            Mandatory = $false,
            Position = 3
        )]
        [string]$IPAddress

    )

    Test-NetboxConnection

    $CreateRequest = @{
        name = $Name
        protocol = $Protocol
        group_id = $GroupId
    }

    $FhrpGroup = Get-NbxFhrpGroup -GroupId $GroupId -Name $Name
    if (!$FhrpGroup) {
        Write-Verbose "POST`n$($CreateRequest | ConvertTo-Json -Depth 5)"
        Set-NetboxObject -Method Post -Uri "$Global:NbxUrl/api/ipam/fhrp-groups/" -Body $CreateRequest
    }
    else {
        Write-Verbose "PATCH`n$($CreateRequest | ConvertTo-Json -Depth 5)"
        Set-NetboxObject -Method Patch -Uri "$Global:NbxUrl/api/ipam/fhrp-groups/$($FhrpGroup.id)/" -Body $CreateRequest
    }

    if ($IPAddress) {
        [void](New-NbxIPAddress -IPAddress $IPAddress -FhrpName $Name -Force)
    }

    $FhrpGroup = Get-NbxFhrpGroup -GroupId $GroupId -Name $Name
    return $FhrpGroup
}

function New-NbxVlan {
    param (
        # Vlan ID
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [ValidateRange(1,4094)]
        [int]$VlanId,

        # Vlan Name
        [Parameter(
            Mandatory = $true,
            Position = 1
        )]
        [string]$Name,

        # Vlan site
        [Parameter(
            Mandatory = $true,
            Position = 2
        )]
        [string]$SiteName,

        # Vlan site
        [Parameter(
            Mandatory = $true,
            Position = 3
        )]
        [string[]]$TerminationDeviceName,

        [switch]$Force
    )

    Test-NetboxConnection
    $Vlan = Get-NbxVlan -VlanId $VlanId -SiteName $SiteName

    if ($Vlan) {
        Write-Warning "Vlan $VlanId exists in site $SiteName."
        if (!$Force) {
            return $Vlan
        }
    }

    $TerminationDevices = @()
    foreach ($DeviceName in $TerminationDeviceName) {
        $TerminationDevices += Get-NbxDevice $DeviceName | Select-Object id
    }

    $CreateRequest = @{
        vid = $VlanId
        name = $Name
        site = (Get-NbxSite $SiteName).id
        group = (Get-NbxVlanGroup -SiteName $SiteName).id
        custom_fields = @{
            vlan_termination_device = $TerminationDevices
        }
    }

    if (!$Vlan) {
        Set-NetboxObject -Method Post -Uri "$Global:NbxUrl/api/ipam/vlans/" -Body $CreateRequest
    }
    else {
        Set-NetboxObject -Method Patch -Uri "$Global:NbxUrl/api/ipam/vlans/$($Vlan.id)/" -Body $CreateRequest
    }
    $Vlan = Get-NbxVlan -VlanId $VlanId -SiteName $SiteName
    return $Vlan
}

function New-NbxPrefix {
    [CmdletBinding()]
    param (
        # Prefix CIDR
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [string]$CIDR,

        # Description
        [Parameter(
            Mandatory = $true
        )]
        [string]$Description,

        # Prefix role
        [Parameter(
            Mandatory = $true
        )]
        [ValidateScript({
            if (Get-NbxIpamRole $PSItem) {
                return $true
            }
            else {
            throw "Role $PSItem is invalid. Valid are: $([string]::Join(', ',(Get-NbxIpamRole).Name))"
            }
        })]
        [string]$RoleName,

        # Site
        [Parameter(
            Mandatory = $true
        )]
        [string]$SiteName,

        # VLAN
        [Parameter(
            Mandatory = $true
        )]
        [int]$VlanId,

        [switch]$Force
    )

    Test-NetboxConnection
    $Prefix = Get-NbxPrefix $CIDR

    if ($Prefix) {
        Write-Warning "Prefrix $CIDR exists."
        if (!$Force) {
            return $Vlan
        }
    }

    $CreateRequest = @{
        prefix = $CIDR
        vlan = (Get-NbxVlan -VlanId $VlanId -SiteName $SiteName).id
        scope_type = 'dcim.site'
        scope_id = (Get-NbxSite $SiteName).id
        description = $Description
        role = Get-NbxIpamRole $RoleName | Select-Object id
    }
    Write-Verbose ($CreateRequest | ConvertTo-Json -Depth 5)

    if (!$Prefix) {
        Set-NetboxObject -Method Post -Uri "$Global:NbxUrl/api/ipam/prefixes/" -Body $CreateRequest
    }
    else {
        Set-NetboxObject -Method Patch -Uri "$Global:NbxUrl/api/ipam/prefixes/$($Prefix.id)/" -Body $CreateRequest
    }
    $Prefix = Get-NbxPrefix $CIDR
    return $Prefix

}

#endregion

#region Set
function Set-NbxInterfacePrimaryMac {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [string]$DeviceName,

        [Parameter(
            Mandatory = $true,
            Position = 1
        )]
        [string]$InterfaceName,

        [Parameter(
            Mandatory = $true,
            Position = 2
        )]
        [string]$MacAddress
    )

    Test-NetboxConnection

    $Interface = Get-NbxInterface -DeviceName $DeviceName | Where-Object { $PSItem.name -eq $InterfaceName }

    if (!$Interface) {
        Write-Error "Interface '$InterfaceName' not found on device '$DeviceName'."
        return
    }

    $mac = Get-NetboxObject -Uri "$Global:NbxUrl/api/dcim/mac-addresses/?mac_address=$MacAddress&assigned_object_id=$($Interface.id)"
    if ($mac.results.Count -eq 0) {
        Write-Verbose ($NbxPostHeaders | ConvertTo-Json -Depth 5)
        $MacBody = @{
            mac_address = $MacAddress
            assigned_object_type = "dcim.interface"
            assigned_object_id = $Interface.id
        } | ConvertTo-Json -Depth 5
        Write-Verbose $MacBody
        $mac = Set-NetboxObject -Method Post -Uri "$Global:NbxUrl/api/dcim/mac-addresses/" -Body $MacBody
    }
    else {
        $mac = $mac.results[0]
    }

    Set-NetboxObject -Method Patch -Uri "$Global:NbxUrl/api/dcim/interfaces/$($Interface.id)/" -Body @{primary_mac_address = $mac.id}
}

function Set-NbxInterfaceFhrpGroup {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [string]$DeviceName,

        [Parameter(
            Mandatory = $true,
            Position = 1
        )]
        [string]$InterfaceName,

        [Parameter(
            Mandatory = $true,
            Position = 2
        )]
        [string]$FhrpGroupName,

        [Parameter(
            Mandatory = $false
        )]
        [ValidateRange(0,255)]
        [int]$Priority = 128
    )

    Test-NetboxConnection

    $Interface = Get-NbxInterface -DeviceName $DeviceName | Where-Object { $PSItem.name -eq $InterfaceName }

    if (!$Interface) {
        throw "Interface '$InterfaceName' not found on device '$DeviceName'."
    }

    $FhrpGroup = Get-NbxFhrpGroup -Name $FhrpGroupName

    if (!$FhrpGroup) {
        throw "FHRP group '$FhrpGroupName' not found."
    }

    $CreateRequest = @{
        group = $FhrpGroup.id
        interface_type = "dcim.interface"
        interface_id = $Interface.id
        priority = $Priority
    }

    $Assignment = (Get-NetboxObject -Uri "$Global:NbxUrl/api/ipam/fhrp-group-assignments/?interface_id=$($Interface.id)&group_id=$($FhrpGroup.id)").results
    if ($Assinment) {
        return $Assignment
    }

    Set-NetboxObject -Method Post -Uri "$Global:NbxUrl/api/ipam/fhrp-group-assignments/" -Body $CreateRequest

}
#endregion