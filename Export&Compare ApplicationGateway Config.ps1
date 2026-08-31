

# List of App Gateways
$ApplicationGatewayName = @(
    "APG"
)

$Resource_Group = "RG"
$a = @()      # <‑ define once, outside the loop
$lfs = @()
$lrule = @()
$lbs = @()
$lbp = @()
$Health = @()
$sr_no = 0
foreach ($each_apg in $ApplicationGatewayName) {
    Write-Output $each_apg
    $Appgw = Get-AzApplicationGateway -Name $each_apg -ResourceGroupName $Resource_Group
    # Pre-fetch once per AppGW
    $allRules = Get-AzApplicationGatewayRequestRoutingRule     -ApplicationGateway $Appgw
    $allListeners = Get-AzApplicationGatewayHttpListener          -ApplicationGateway $Appgw
    $allFrontendPorts = Get-AzApplicationGatewayFrontendPort          -ApplicationGateway $Appgw
    $allBackendPools = Get-AzApplicationGatewayBackendAddressPool    -ApplicationGateway $Appgw
    $allBackendSettings = Get-AzApplicationGatewayBackendHttpSetting    -ApplicationGateway $Appgw
    $allRedirects = Get-AzApplicationGatewayRedirectConfiguration -ApplicationGateway $Appgw
    $allSslProfiles = Get-AzApplicationGatewaySslProfile            -ApplicationGateway $Appgw
    $allHP = Get-AzApplicationGatewayProbeConfig -ApplicationGateway $Appgw
    
    $healthlist = @()
    $healthlist = Get-AzApplicationGatewayBackendHealth -Name $each_apg -ResourceGroupName $Resource_Group |
    % BackendAddressPools | % {
        $p = ($_.BackendAddressPool.Id -split '/')[-1]
        $_.BackendHttpSettingsCollection | % {
            $b = ($_.BackendHttpSettings.Id -split '/')[-1]
            $_.Servers | % { [PSCustomObject]@{apg = $each_apg; Pool = $p; BSname = $b; Address = $_.Address; Health = $_.Health } }
        }
    }

    foreach ($rule in $allRules) {
        # You already have the full rule object: $rule
        $BackendAddressPool = ($rule.BackendAddressPool.Id -split '/')[-1]
        $BackendHttpSettings = ($rule.BackendHttpSettings.Id -split '/')[-1]
        $HttpListener = ($rule.HttpListener.Id -split '/')[-1]
        $Listeners = $allListeners | Where-Object Name -eq $HttpListener
        $frontendPortName = ($Listeners.FrontendPort.Id -split '/')[-1]
        $frontendPort = $allFrontendPorts | Where-Object Name -eq $frontendPortName
        $port = $frontendPort.Port
        # Reset all per-rule variables
        $BackendAddresses = @()
        $BESettings = $null
        $hpname = $null
        $HP = $null
        $health_status = $null
        $RedirectConfig1 = ""
        $RedirectC_status = "No"

        if ($rule.RedirectConfiguration) {
            $redirectName = ($rule.RedirectConfiguration.Id -split '/')[-1]
            $RedirectConfig = $allRedirects | Where-Object Name -eq $redirectName
            $RedirectConfig1 = ($RedirectConfig.TargetListener.Id -split '/')[-1]
            $RedirectC_status = "Yes"

            # IMPORTANT: force backend fields empty
            $BackendAddresses = @()
            $BESettings = $null
            $hpname = ""
            $HP = $null
            $health_status = ""
        }
        else {
            #Get BS
            $BESettings = $allBackendSettings | Where-Object Name -eq $BackendHttpSettings
            #Get HP
            $hpname = ($BESettings.Probe.Id -split '/')[-1]
            $HP = $allHP | Where-Object Name -eq $hpname
            #Get Health
            $health_status = ($healthlist | Where-Object { $_."BSname" -eq $BackendHttpSettings }).Health
           
            #Get BP
            $BackendPool = $allBackendPools | Where-Object Name -eq $BackendAddressPool
            $BackendAddresses = @(
                $BackendPool.BackendAddresses.IpAddress +
                $BackendPool.BackendAddresses.Fqdn
            )
        }
        # Hostname / host type
        if ($Listeners.HostName) {
            $fhostname = $Listeners.HostName
            $hosttype = "Single"
        }
        else {
            $fhostname = $Listeners.HostNames -join "; "
            $hosttype = "Multiple/Wildcard"
        }
        # SSL profile & TLS
        $ssl_profile = ""
        $tls_version = "Default"
        if ($Listeners.SslProfile) {
            $ssl_profile = ($Listeners.SslProfile.Id -split '/')[-1]
            $profile = $allSslProfiles | Where-Object Name -eq $ssl_profile
            $sslpolicy = Get-AzApplicationGatewaySslProfilePolicy -SslProfile $profile
            $tls_version = $sslpolicy.MinProtocolVersion
        }
        # SSL certificate name
        $sslCertName = ""
        if ($Listeners.SslCertificate) {
            $sslCertName = ($Listeners.SslCertificate.Id -split '/')[-1]
        }
        # Listener type
        $frontendName = ($Listeners.FrontendIPConfiguration.Id -split '/')[-1]
        if ($frontendName -match "public") { $listenerType = "Public" }
        elseif ($frontendName -match "private") { $listenerType = "Private" }
        else { $listenerType = "Unknown" }
        $a += [PSCustomObject]@{
            "APG"                                    = $each_apg
            "Hostname"                               = $fhostname
            "Frontend Port"                          = $port
            "Listner Type"                           = $listenerType
            "Frontend Protocol"                      = $Listeners.Protocol
            "Listner Name"                           = $HttpListener
            "SSL Certificate"                        = $sslCertName
            "SSL Profile"                            = $ssl_profile
            "TLS Version"                            = $tls_version
            "Host type"                              = $hosttype
            "Rule"                                   = $rule.Name
            "Redirection Enable"                     = $RedirectC_status
            "Redirection Listner"                    = $RedirectConfig1
            "Backend Settings"                       = $BackendHttpSettings
            "Backend Port"                           = $BESettings.Port
            "Backend Protocol"                       = $BESettings.Protocol
            "Backend CookieBasedAffinity"            = $BESettings.CookieBasedAffinity
            "Backend RequestTimeout"                 = $BESettings.RequestTimeout
            "Backend ConnectionDraining"             = $BESettings.ConnectionDraining
            "Backend Probe"                          = if ($BESettings.Probe) { ($BESettings.Probe.Id -split '/')[-1] } else { "" }
            "Backend HostName"                       = $BESettings.HostName
            "Backend PickHostNameFromBackendAddress" = $BESettings.PickHostNameFromBackendAddress
            "HP Name"                                = $hpname
            "HP Protocol"                            = $HP.Protocol
            "HP Host"                                = $HP.Host
            "HP Timeout"                             = $HP.Timeout
            "HP BS_Host"                             = $HP.PickHostNameFromBackendHttpSettings
            "HP Match"                               = $HP.Match.StatusCodes
            "Health"                                 = $health_status
            "Backend Pool"                           = $BackendAddressPool
            "Backend Pool IP or FQDN"                = ($BackendAddresses -join "; ")
        }
        $lfs += [PSCustomObject]@{
            "APG"               = $each_apg
            "id_Hostname1"      = $fhostname
            "id_FPort"          = $port
            "Hostname"          = $fhostname
            "Frontend Port1"    = $port
            "Listner Type"      = $listenerType
            "Frontend Protocol" = $Listeners.Protocol
            "Listner Name"      = $HttpListener
            "SSL Certificate"   = $sslCertName
            "SSL Profile"       = $ssl_profile
            "TLS Version"       = $tls_version
            "Host type"         = $hosttype
        }
        $lrule += [PSCustomObject]@{
            "APG"                 = $each_apg
            "id_Hostname1"        = $fhostname
            "id_FPort"            = $port      
            "Rule"                = $rule.Name
            "Redirection Enable"  = $RedirectC_status
            "Redirection Listner" = $RedirectConfig1
            "Backend Settings"    = $BackendHttpSettings
        }
        $lbs += [PSCustomObject]@{
            "APG"                                    = $each_apg
            "id_Hostname1"                           = $fhostname
            "id_FPort"                               = $port
            "Backend Settings"                       = $BackendHttpSettings
            "Backend Port"                           = $BESettings.Port
            "Backend Protocol"                       = $BESettings.Protocol
            "Backend CookieBasedAffinity"            = $BESettings.CookieBasedAffinity
            "Backend RequestTimeout"                 = $BESettings.RequestTimeout
            "Backend Probe"                          = if ($BESettings.Probe) { ($BESettings.Probe.Id -split '/')[-1] } else { "" }
            "Backend HostName"                       = $BESettings.HostName
            "Backend PickHostNameFromBackendAddress" = $BESettings.PickHostNameFromBackendAddress
        }
        $lbp += [PSCustomObject]@{
            "APG"                     = $each_apg
            "id_Hostname1"            = $fhostname
            "id_FPort"                = $port
            "Backend Pool"            = $BackendAddressPool
            "Backend Pool IP or FQDN" = ($BackendAddresses -join "; ")
        }
        $Health += [PSCustomObject]@{
            "APG"          = $each_apg
            "id_Hostname1" = $fhostname
            "id_FPort"     = $port
            "HP Name"      = $hpname
            "HP Protocol"  = $HP.Protocol
            "HP Host"      = $HP.Host
            "HP Timeout"   = $HP.Timeout
            "HP BS_Host"   = $HP.PickHostNameFromBackendHttpSettings
            "HP Match"     = $HP.Match.StatusCodes
            "Health"       = $health_status
        }
    }
}
$ApplicationGatewayName_csv = "apg.csv"
$a | Export-Csv -Path $ApplicationGatewayName_csv -NoTypeInformation
$ApplicationGatewayName_csv
#LOOP
function ask {
    while ($true) {
        $url = ""
        #  $port = ""
        while ([string]::IsNullOrWhiteSpace($url)) {
            $url = Read-Host "Enter a URL"
        }
        cls
        $url
        for ($i = 0; $i -lt 5; $i++) {
            if ($i -eq 0) {
                $x = $lfs
                $w = "Listner______"
            }
            elseif ($i -eq 1) {
                $x = $lrule
                $w = "Rule_________"
            }
            elseif ($i -eq 2) {
                $x = $lbs
                $w = "Backend Settings__________"
            }
            elseif ($i -eq 3) {
                $x = $lbp
                $w = "Backend Pool___________"
            }
            elseif ($i -eq 4) {
                $x = $Health
                $w = "Health___________"
            }
            $output = $null
            if ($url.Contains(":")) {
                $urlHost = ($url -split ":")[0]
                $port = [int](($url -split ":")[1])
                $output = $x |
                Where-Object {
                    $_.id_Hostname1 -eq $urlHost -and
                    $_.id_FPort -eq $port
                }
            }
            else {
                $output = $x | Where-Object {
                    $_.id_Hostname1 -eq $url
                }
            }
            Write-Output "$w"
            $output | Select-Object * -ExcludeProperty id_Hostname1, id_FPort | Format-Table -AutoSize        
        }
       
        Write-Output "************************************************************************************************************************************************************************************************`n`n`n`n"
        
        #Write-Output $output | Format-Table
    }
}
#ask
