

$code = "##########################################" 

$client_id = '***************' 

$client_secret = "##########################" 

$Export_path = "C:\Users\nitikesh\Downloads\disk site247\output.csv" 

 

$script:results = @() 

$script:a = @()#$csv | Export-Csv -Path "C:\Users\nitikesh\Downloads\Site247 api\Output.csv" 

  

$auth_uri = "https://accounts.zoho.in/oauth/v2/token" 

$timeout = 0 

#$refresh_token_value = "" 

#First time Login and generate refresh code 

function first_login { 

    Write-Output "Generating Refresh code" 

    $headers = @{ 

        'Content-Type' = 'application/x-www-form-urlencoded' 

    } 

    $body = @{ 

        'client_id'     = $client_id 

        'client_secret' = $client_secret 

        'code'          = $code 

        'grant_type'    = 'authorization_code' 

    } 

    $response1_fa = Invoke-RestMethod -Uri $auth_uri -Method Post -Headers $headers -Body $body -DisableKeepAlive 

    Write-Output $body 

  

    $script:refresh_token_value = $response1_fa.refresh_token 

    if ($refresh_token_value.Length -eq 0) { 

        Write-Output "The Code is Invalid Exiting" 

        Exit 

    } 

    Write-Output "Refresh token: $($refresh_token_value)" 

    Start-Sleep 2 

} 

  

#Generate Code 

function refresh_tokenf { 

    $headers1 = @{ 

        'Content-Type' = 'application/x-www-form-urlencoded' 

    } 

    $body1 = @{ 

        'client_id'     = $client_id 

        'client_secret' = $client_secret 

        'refresh_token' = $refresh_token_value 

        'grant_type'    = 'refresh_token' 

    } 

    $access_key = Invoke-RestMethod -Uri $auth_uri -Method Post -Headers $headers1 -Body $body1 -DisableKeepAlive 

    Write-Output "Access total:  $($access_key.access_token)" 

  

    if ($access_key.access_token.Length -eq 0) { 

        Write-Output "The code is expired or invalid. Please enter a new code. (Error at line 46)" 

        Exit     

    } 

    $script:d_headers = @{ 

        "Authorization" = "Zoho-oauthtoken $($access_key.access_token)" 

        "Accept"        = "application/json, version=2.0" 

    } 

    Start-Sleep 2 

} 

function Calling_API { 

    try { 

        $script:raw_output = Invoke-RestMethod -Uri $API_url -Method Get -Headers $d_headers -DisableKeepAlive -ErrorAction Stop 

        $timeout = 0 

    } 

    catch { 

        if ($timeout -lt 6) { 

            refresh_tokenf 

            Write-Host "Token timeout." 

        } 

        else { 

            Write-Output "Code expired or too many requests. Please use a new code. " 

            Exit     

        } 

        $timeout += 1 

    } 

    $VM_name = $raw_output.data.group_data.SERVER.name -split "; " | ForEach-Object { $_.Trim() } 

    $CPU = $raw_output.data.group_data.SERVER.attribute_data."0".CPUUSEDPERCENT -split "; " | ForEach-Object { $_.Trim() } 

    $Memory = $raw_output.data.group_data.SERVER.attribute_data."0".MEMUSEDPERCENT -split "; " | ForEach-Object { $_.Trim() } 

    

    if (-not ($a.Time -contains $add_column)) { 

        $a += [PSCustomObject]@{ 

            Time = $add_column 

        } 

    } 

    for ($i = 0; $i -lt $VM_name.Count; $i++) { 

        $VM_cpu = "CPU $($VM_name[$i] -split "-" | Select-Object -First 1)" 

        $VM_memory = "Memory $($VM_name[$i] -split "-" | Select-Object -First 1)" 

             

        if (-not ($a.PSObject.Properties.Name -contains $VM_cpu)) { 

            #Add-Member -InputObject $a -MemberType NoteProperty -Name $CPU_name -Value "a" -Force 

            $q = $a | Add-Member -MemberType NoteProperty -Name $VM_cpu -Value "" -PassThru -Force 

        } 

        if (-not ($a.PSObject.Properties.Name -contains $VM_memory)) { 

            #Add-Member -InputObject $a -MemberType NoteProperty -Name $CPU_name -Value "a" -Force 

            $q = $a | Add-Member -MemberType NoteProperty -Name $VM_memory -Value "" -PassThru -Force 

        } 

        $targeted_time = $a | Where-Object { $_.Time -eq $add_column } 

        $targeted_time."$VM_cpu" = $CPU[$i] # Set appropriate value for CPU here 

        $targeted_time."$VM_memory" = $Memory[$i] # Set appropriate value for Memory here 

    } 

    $a | Export-Csv -Path $Export_path -NoTypeInformation -Append 

} 

  

if ($refresh_token_value.Length -eq 0) { 

    first_login 

    refresh_tokenf 

} 

  

# Define the end time as now and start time as 1 month ago 

$endTime = Get-Date 

$startTime = $endTime.AddMonths(-1) 

  

# Define the interval of 15 minutes 

$interval = New-TimeSpan -Minutes 43800 

  

# Get the India Standard Time zone object 

$IST = [System.TimeZoneInfo]::FindSystemTimeZoneById("India Standard Time") 

  

$count = 0 

$currentTime = $startTime 

while ($currentTime -lt $endTime) { 

    

    # Convert current start and stop times to IST 

    $startIST = [System.TimeZoneInfo]::ConvertTime($currentTime, $IST) 

    $endIST = [System.TimeZoneInfo]::ConvertTime($currentTime + $interval, $IST) 

    # Format the date/time in ISO format without the timezone info 

    $startString = $startIST.ToString("yyyy-MM-ddTHH:mm:ss") 

    $endString = $endIST.ToString("yyyy-MM-ddTHH:mm:ss") 

    $script:add_column = $startString.Substring(5, 11) + "_TO_" + $endString.Substring(5, 11) 

    Write-Output $add_column 

    $script:API_url = "https://www.site24x7.in/api/reports/performance?period=50&metric_aggregation=4&start_date=$startString%2B0530&end_date=$endString%2B0530" 

    Calling_API 

    # Increment by the interval 

    $currentTime += $interval 

    $count = $count + 1 

    if ($count -eq 60) { 

        refresh_tokenf 

        $count = 0     

    } 

    # Start-Sleep 2 

    Write-Output $count 

} 

#formating 

#$csv | Export-Csv -Path "C:\Users\nitikesh\Downloads\Site247 api\Output.csv" 