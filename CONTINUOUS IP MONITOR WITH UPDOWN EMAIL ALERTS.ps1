# ==============================================================
# CONTINUOUS IP MONITOR WITH UP/DOWN EMAIL ALERTS
# ==============================================================

# --------------------------------------------------------------
# Continuous IP Monitor with Email Alerts & Unified Logging
# Author  : Nitikesh Tambe
# Date    : 2025-10-30
# Version : 2.0.0
# --------------------------------------------------------------
# Features:
# - Pings multiple IPs every 30 seconds
# - Sends alert email immediately after 3 consecutive failures
# - Re-sends DOWN alert every 5 minutes if still down
# - Sends UP alert immediately when IP recovers
# - Unified single log file with timestamps & alignment
# --------------------------------------------------------------

# ======= CONFIGURATION =======
#SAMPLE= AppGateway

# IPs and their Object Names
$AppGateways = @{
    "IPAddress"   = "Object Name"
    "IPAddress" = "Object Name"   
} 

# Email Settings
$SmtpServer = "smtp.contoso.com"
$SmtpPort = 25
$From = "application-gateway@contoso.com"
$Username = "application-gateway@contoso.com"
$To = @("a@contoso.com", "b@contoso.com")

# Logging Folder and File
$LogFolder = "C:\Application gateway health probe\Logs"
if (-not (Test-Path $LogFolder)) {
    New-Item -Path $LogFolder -ItemType Directory | Out-Null
}
$LogFile = Join-Path $LogFolder "ApplicationGateway_StatusLogs.txt"

# ======= TRACKING VARIABLES =======
$FailureCount = @{}
$LastAlertTime = @{}
$IsDown = @{}
$script:downcount = 0

foreach ($ip in $AppGateways.Keys) {
    $FailureCount[$ip] = 0
    $LastAlertTime[$ip] = (Get-Date).AddMinutes( - 10)
    $IsDown[$ip] = $false
}

# ======= FUNCTIONS =======
function Write-Log($status, $name, $ip, $message) {
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $line = "{0,-20} {1,-16} {2,-15} {3}" -f $timestamp, $name, $ip, $message
    Add-Content -Path $LogFile -Value $line
}

function Send-AlertEmail($ip, $status) {
    $name = $AppGateways[$ip]
    $time = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    if ($status -eq "Down") {
        $Subject = "[High Alert] Server Down | $name ($ip)"
        $Body = @"
ALERT: Server Down
Name      : $name
IP Address: $ip
Time      : $($LastAlertTime[$ip])
Status    : Unreachable ($downcount consecutive ping failures)

This is an automated alert.

Thank you,
Team Infra
"@
    }
    elseif ($status -eq "Up") {
        $Subject = "[High Alert] Server UP | $name ($ip)"
        $Body = @"
Recovery Notice: Server Back Online

Name      : $name
IP Address: $ip
Time      : $($LastAlertTime[$ip])
Status    : Reachable again

This is an automated recovery notification.

Thank you,
Team Infra
"@
    }
    try {
        Send-MailMessage -From $From -To $To -Subject $Subject -Body $Body -SmtpServer $SmtpServer -Port $SmtpPort    
    }
    catch {
        Write-Log "ERROR" $name $ip " Email send failure: $_"
    }
}

# ======= MAIN MONITORING LOOP =======
while ($true) {
    foreach ($ip in $AppGateways.Keys) {
        $name = $AppGateways[$ip]
        $ping = Test-Connection -ComputerName $ip -Count 1 -Quiet -ErrorAction SilentlyContinue

        if ($ping) {
            if ($IsDown[$ip]) {
                # If it was down earlier and now up
                $IsDown[$ip] = $false
                $FailureCount[$ip] = 0
                im $LastAlertTe[$ip] = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
                Send-AlertEmail $ip "Up"
                Write-Log "UP" $name $ip "UP – $name ($ip) is reachable again."

            }
            else {
                $FailureCount[$ip] = 0
            }
        }
        else {
            $FailureCount[$ip]++
            if ($FailureCount[$ip] -ge 3) {
                $elapsed = (New-TimeSpan -Start $LastAlertTime[$ip] -End (Get-Date)).TotalMinutes

                # Immediate first DOWN alert
                if (-not $IsDown[$ip]) {
                    $downcount = $FailureCount[$ip]
                    $IsDown[$ip] = $true
                    $LastAlertTime[$ip] = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
                    Send-AlertEmail $ip "Down"
                    Write-Log "DOWN" $name $ip "DOWN – $name ($ip) is not reachable."
                }
                # Re-send every 5 minutes if still down
                elseif ($elapsed -ge 5) {
                    $downcount = $FailureCount[$ip]
                    Send-AlertEmail $ip "Down"
                }
            }
        }
    }
    Start-Sleep -Seconds 30
}
