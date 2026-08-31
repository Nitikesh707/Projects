#Creating Resource Group
Write-Output "Creating Resource Group"
	$resourceGroupName = "RG"
$retryCount = 0
while ($retryCount -lt 200) {
    $resourceGroup = Get-AzResourceGroup -Name $resourceGroupName -ErrorAction SilentlyContinue
 
    if ($resourceGroup) {
        Write-Output "✅ Resource group '$resourceGroupName' is already available."
        break
    }
    else {
        if ($retryCount -eq 0) {
            New-AzResourceGroup -Name $resourceGroupName -Location "South India"
            Write-Output "Creating RG"
        }
        if ($retryCount -eq 20) {
            Write-Output "Resource group creation failed: Exiting."
            Exit
        }
        Write-Output "⏳ Waiting for resource group '$resourceGroupName' to be created... (Attempt $($retryCount + 1)/20)"
        Start-Sleep -Seconds 2
        $retryCount++
    }
}
 
Write-Output "Now we will take snapshots of the OS and DATA disks"
$servers = Import-Csv "vm.csv"
 
$count = 0
Write-Output "Begin Azure Snapshot ..."
foreach ($server in $servers) {
    #OS disk Snapshot
    Write-Output ("Taking OS Disk snapshot of VM: " + $server.NAME)
    $vm = Get-AzVM -ResourceGroupName $server."RESOURCE GROUP" -Name $server."NAME"
    $tags = @{
        "DiskName" = $vm.StorageProfile.OsDisk.Name
    }
 
    $OS_SNPName = $server."Name" + "_OSDisk"
 
    $os_snapshot_config = New-AzSnapshotConfig -SourceUri $vm.StorageProfile.OsDisk.ManagedDisk.Id -Location $server.LOCATION -Tag $tags -CreateOption copy
    $snapshot = New-AzSnapshot -Snapshot $os_snapshot_config -SnapshotName $OS_SNPName -ResourceGroupName $resourceGroup.ResourceGroupName
    Write-Output ("OS Disk snapshot of VM: " + $vm.StorageProfile.OsDisk.Name)
 
    #Data Disk Snapshot
    if ($vm.StorageProfile.DataDisks.Count -ge 1) {
        Write-Output "Taking Snapshot of DataDisk"
       
        for ($i = 0; $i -le $vm.StorageProfile.DataDisks.Count - 1; $i++) {
 
            $tags1 = @{
                "DiskName" = $vm.StorageProfile.DataDisks[$i].Name
                "LUN"      = "$($vm.StorageProfile.DataDisks[$i].Lun)"
            }
            $DD_SNPName = $server."Name" + "_DataDisk_" + $i
            $snapshot1 = New-AzSnapshotConfig -SourceUri $vm.StorageProfile.DataDisks[$i].ManagedDisk.Id -Location $server.LOCATION -Tag $tags1 -CreateOption copy
            $z = New-AzSnapshot -Snapshot $snapshot1 -SnapshotName $DD_SNPName  -ResourceGroupName $resourceGroup.ResourceGroupName
            Write-Output ("DataDisk Disk snapshot of VM: " + $vm.StorageProfile.DataDisks[$i].Name)
        }
    }
}
