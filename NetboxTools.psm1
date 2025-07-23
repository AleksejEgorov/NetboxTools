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
        Authorization = "Token $Token"
        Accept = "application/json; indent=4; charset=utf-8"
    }

    $Global:NbxPostHeaders = @{
        Authorization = "Token $Token"
        'Content-Type' = 'application/json'
    }

}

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

#region Get

function Get-NbxInterface {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [string]$DeviceName
    )

    Test-NetboxConnection
    return (Invoke-RestMethod -Uri "$Global:NbxUrl/api/dcim/interfaces/?device=$DeviceName&limit=1000" -Headers $NbxGetHeaders -Method Get).results

}


function Get-NbxDevice {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [string]$DeviceName
    )

    Test-NetboxConnection
    return (Invoke-RestMethod -Uri "$Global:NbxUrl/api/dcim/devices/?name=$DeviceName&limit=1000" -Headers $NbxGetHeaders -Method Get).results

}


function Get-NbxIPAddress {
    [CmdletBinding()]
    param (
        [Parameter(
            Mandatory = $true,
            Position = 0
        )]
        [string]$IPAddress
    )

    Test-NetboxConnection
    return (Invoke-RestMethod -Uri "$Global:NbxUrl/api/ipam/ip-addresses/?address=$IPAddress&limit=1000" -Headers $NbxGetHeaders -Method Get).results

}
#endregion

#region New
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

    if (!$Device -eq 0) {
        Write-Error "Device '$DeviceName' not found."
        return
    }


    Invoke-RestMethod -Method Post -Uri "$Global:NbxUrl/api/dcim/interfaces/" -Headers $NbxPostHeaders -Body (@{
        name = $InterfaceName
        device = $Device.results[0].id
        type = $InterfaceType
    } | ConvertTo-Json -Depth 5) | Out-Null
    Get-NbxInterface -DeviceName $DeviceName | Where-Object { $PSItem.name -eq $InterfaceName }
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

    $mac = Invoke-RestMethod -Uri "$Global:NbxUrl/api/dcim/mac-addresses/?mac_address=$MacAddress&assigned_object_id=$($Interface.id)" -Headers $NbxGetHeaders -Method Get
    if ($mac.results.Count -eq 0) {
        Write-Verbose ($NbxPostHeaders | ConvertTo-Json -Depth 5)
        $MacBody = @{
            mac_address = $MacAddress
            assigned_object_type = "dcim.interface"
            assigned_object_id = $Interface.id
        } | ConvertTo-Json -Depth 5
        Write-Verbose $MacBody
        $mac = Invoke-RestMethod -Method Post -Uri "$Global:NbxUrl/api/dcim/mac-addresses/" -Headers $NbxPostHeaders -Body $MacBody
    }
    else {
        $mac = $mac.results[0]
    }

    Invoke-RestMethod -Method Patch -Uri "$Global:NbxUrl/api/dcim/interfaces/$($Interface.id)/" -Headers $NbxPostHeaders -Body (@{ primary_mac_address = $mac.id } | ConvertTo-Json -Depth 5)
}
#endregion