$VM_csv = Import-Csv -path "C:\Users\Nitikesh\Downloads\costing\AzureVirtualMachines (7).csv" 

$Disk_csv = Import-Csv -path "C:\Users\Nitikesh\Downloads\costing\Azuredisks (1).csv"  

$exportfile = "C:\Users\Nitikesh\Downloads\costing\Azure Price calculator CI.csv"  

 
 

$exchange_rate = 89.98 

$location = "centralindia" 

 
 

$cache_vm = @() 

$cache_disk = @() 

 
 
 

$Disks = @()  

$a = @()  

 
 

function Get-DiskType1 {  

 
 

    param(  

 
 

        [int]$diskSizeGB,   

 
 

        [string]$disktype2  

 
 

    )  

 
 

    switch ($disktype2) {  

 
 

        "Premium SSD LRS" {  

 
 

            switch ($diskSizeGB) {  

 
 

                { $_ -le 4 } { return @{ DiskType = "P1"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 8 } { return @{ DiskType = "P2"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 16 } { return @{ DiskType = "P3"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 32 } { return @{ DiskType = "P4"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 64 } { return @{ DiskType = "P6"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 128 } { return @{ DiskType = "P10"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 256 } { return @{ DiskType = "P15"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 512 } { return @{ DiskType = "P20"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 1024 } { return @{ DiskType = "P30"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 2048 } { return @{ DiskType = "P40"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 4096 } { return @{ DiskType = "P50"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 8192 } { return @{ DiskType = "P60"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 16384 } { return @{ DiskType = "P70"; TOD = "Premium SSD Managed Disks" } }  

 
 

                { $_ -le 32767 } { return @{ DiskType = "P80"; TOD = "Premium SSD Managed Disks" } }  

 
 

                default { return @{ DiskType = "Unknown"; TOD = "Unknown" } }  

 
 

            }  

 
 

        }  

 
 

           

 
 

        "Standard SSD LRS" {  

 
 

            switch ($diskSizeGB) {  

 
 

                { $_ -le 4 } { return @{ DiskType = "E1"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 8 } { return @{ DiskType = "E2"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 16 } { return @{ DiskType = "E3"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 32 } { return @{ DiskType = "E4"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 64 } { return @{ DiskType = "E6"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 128 } { return @{ DiskType = "E10"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 256 } { return @{ DiskType = "E15"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 512 } { return @{ DiskType = "E20"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 1024 } { return @{ DiskType = "E30"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 2048 } { return @{ DiskType = "E40"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 4096 } { return @{ DiskType = "E50"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 8192 } { return @{ DiskType = "E60"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 16384 } { return @{ DiskType = "E70"; TOD = "Standard SSD Managed Disks" } }  

 
 

                { $_ -le 32767 } { return @{ DiskType = "E80"; TOD = "Standard SSD Managed Disks" } }  

 
 

                default { return @{ DiskType = "Unknown"; TOD = "Unknown" } }  

 
 

            }   

 
 

        }  

 
 

        "Standard HDD LRS" {  

 
 

            switch ($diskSizeGB) {  

 
 

                { $_ -le 32 } { return @{ DiskType = "S4"; TOD = "Standard HDD Managed Disks" } }  

 
 

                { $_ -le 64 } { return @{ DiskType = "S6"; TOD = "Standard HDD Managed Disks" } }  

 
 

                { $_ -le 128 } { return @{ DiskType = "S10"; TOD = "Standard HDD Managed Disks" } }  

 
 

                { $_ -le 256 } { return @{ DiskType = "S15"; TOD = "Standard HDD Managed Disks" } }  

 
 

                { $_ -le 512 } { return @{ DiskType = "S20"; TOD = "Standard HDD Managed Disks" } }  

 
 

                { $_ -le 1024 } { return @{ DiskType = "S30"; TOD = "Standard HDD Managed Disks" } }  

 
 

                { $_ -le 2048 } { return @{ DiskType = "S40"; TOD = "Standard HDD Managed Disks" } }  

 
 

                { $_ -le 4096 } { return @{ DiskType = "S50"; TOD = "Standard HDD Managed Disks" } }  

 
 

                { $_ -le 8192 } { return @{ DiskType = "S60"; TOD = "Standard HDD Managed Disks" } }  

 
 

                { $_ -le 16384 } { return @{ DiskType = "S70"; TOD = "Standard HDD Managed Disks" } }  

 
 

                { $_ -le 32767 } { return @{ DiskType = "S80"; TOD = "Standard HDD Managed Disks" } }  

 
 

                default { return @{ DiskType = "Unknown"; TOD = "Unknown" } }  

            } 

        }  

        default {  

            return @{ DiskType = "Unknown"; TOD = "Invalid disk type" }  

        }  

    }  

}  

 
 

function fdisk { 

    param (  

        [string]$vm_name  

    )  

    $disk_details = @() 

    $disk_cost = 0  

    $specific_vm_disks = $Disk_csv | Where-Object { $_.OWNER -eq $vm_name }  

 
 

    foreach ($each_disk in $specific_vm_disks) {  

        if ($each_disk."DISK STATE" -eq "Attached") { 

 
 

            $Disk_sku = Get-DiskType1 -diskSizeGB $each_disk."SIZE (GIB)" -disktype2 $each_disk."STORAGE TYPE"  

            $Disk_sku_std = ($Disk_sku.DiskType) + " " + ((($each_disk.'STORAGE TYPE' -split ' ')[-1]).Trim()) 

            #Cache 

            if (-not($cache_disk.skuName -contains $Disk_sku_std)) { 

 
 

                $url1 = "https://prices.azure.com/api/retail/prices?`$filter=productName eq '$($Disk_sku.TOD)' and armRegionName eq '$location' and isPrimaryMeterRegion eq true and type eq 'Consumption' and skuName eq '$($Disk_sku.DiskType) $((($each_disk.'STORAGE TYPE' -split ' ')[-1]).Trim())'"  

                $responses1 = Invoke-RestMethod -Uri $url1 -Method Get -DisableKeepAlive 

                $script:cache_disk += $responses1.Items 

            } 

            

            $current_disk = $cache_disk | Where-Object { $_.skuName -eq $Disk_sku_std }      

 
 

            $disk_type1 = $current_disk  | Where-Object { $_.meterName -notmatch "Mount" }  

            $pricing = $current_disk  | Where-Object { $_.meterName -notmatch "Mount" }  

            $pricing1 = $pricing.retailPrice * $exchange_rate  

 
 

            $disk_details += [PSCustomObject]@{  

                Disk_Names = $each_disk.NAME  

                Disk_type  = $disk_type1.productName  

                Disk_size  = $each_disk."SIZE (GIB)"  

                Disk_Price = [int]$pricing1  

            } 

        } 

        $disk_cost = $disk_cost + $pricing1  

 
 

    } 

    #return $disk_details 

    return @{ 

        DiskDetails = $disk_details 

        DiskCost    = $disk_cost 

    } 

} 

 
 
 
 
 
 
 
 
 

foreach ($vm in $VM_csv) {  

 
 

    $Disks = @()  

    $Disk1 = fdisk -vm_name $vm.NAME 

 
 

    Write-Output "Fetching costing of Virtual Machine Named $($vm.NAME)"  

 
 

    $modified = $vm.SIZE -replace "Standard", "" -replace "_", " "  

    $size = $modified.Trim() 

 
 

    #Cache 

    if (-not($cache_vm.meterName -contains $size)) { 

        $url = "https://prices.azure.com/api/retail/prices?`$filter=serviceName eq 'Virtual Machines' and meterName eq '$size' and armRegionName eq '$location'"  

        $responses = Invoke-RestMethod -Uri $url -Method Get -DisableKeepAlive  

        $cache_vm += $responses.Items 

    } 

    $current_vm = $cache_vm | Where-Object { $_.meterName -eq $size }      

 
 

    foreach ($response in $current_vm) {  

 
 

        if ( 

            $response.productName -match "Cloud Services" -or 

            $response.productName -match "CloudServices" 

        ) { 

            continue 

        } 

 
 

        if ($response.reservationTerm.Length -ne 0) {  

            if ($response.reservationTerm -eq "1 Year") {  

                $retailPrice = $response.retailPrice / 8760  

            }  

            if ($response.reservationTerm -eq "3 Years") {  

                $retailPrice = $response.retailPrice / 26280  

            }  

        } 

        else {  

            $retailPrice = $response.retailPrice  

        } 

        $retailPrice = $retailPrice * $exchange_rate  

 
 

        #AHB 

        if ($response.productName -like "*Windows*") {  

            $license = "License"  

        }  

        else {  

            $license = "AHB"              

        }  

 
 

         

        #List 

        $a += [PSCustomObject]@{  

            "Virtual Machine Name" = $vm.NAME  

            "PRIVATE IP ADDRESS"   = $vm."PRIVATE IP ADDRESS"  

            SIZE                   = $vm.SIZE  

            LOCATION               = $location 

            "RESOURCE GROUP"       = $vm."RESOURCE GROUP"  

            "OPERATING SYSTEM"     = $vm."OPERATING SYSTEM"  

            "1 Month Price"        = [int]($retailPrice * 730)  

            "License Mode"         = $license  

            "Current VM License"   = $vm."OS LICENSING BENEFIT"  

            "Type Of Plan"         = $response.type  

            "Reservation Term"     = $response.reservationTerm  

            "Disk Names"           = $Disk1.DiskDetails.Disk_Names -join "; "  

            "Disk type"            = $Disk1.DiskDetails.Disk_type -join "; "  

            "Disk size"            = $Disk1.DiskDetails.Disk_size -join "; "  

            "Disk Price"           = $Disk1.DiskDetails.Disk_Price -join "; "  

            "Total Cost"           = $Disk1.DiskCost 

        } 

    } 

} 

$a | Export-Csv -Path $exportfile -NoTypeInformation  