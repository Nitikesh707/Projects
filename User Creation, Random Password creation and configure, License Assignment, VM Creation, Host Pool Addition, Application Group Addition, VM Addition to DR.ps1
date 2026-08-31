Param (

    [Parameter(Mandatory = $True)]

    [string]$Newid = "".Trim(),

    [Parameter(Mandatory = $True)]

    [string]$License = "".Trim(),

    [Parameter(Mandatory = $True)]

    [string]$email = "".Trim(),

    [Parameter(Mandatory = $True)]

    [string]$Utype = "".Trim(),

    [string]$dr_allow = "".Trim(),

    [string]$fname = "".Trim(),

    [string]$lname = "".Trim()

)

#Automation Variable

$ResourceGroup = "nitikesh"

$AutomationAccount = "Automation"

#Domain Credentials

$domainUser = "serviceuser@tambnick25.onmicrosoft.com"

$domain = "logisticdynamic.nick"

$domainUser_password = "Clinfo@123"

#Globle VM Variable

$g_resourceGroupName = "eus"

$g_Location = "East US"

$g_Vnet = "aadds-vnet"

$g_Subnet = "aadds-subnet"

#DR_region_Variable

$dr_Location = "Central US"

$DR_ResourceGroup = "cus"

#Builtin User Credentials

$VM_builtin_username = "c9support"

$VM_builtin_user_password = ConvertTo-SecureString "Cloud9info@123" -AsPlainText -Force

#Hostpool

$Std_hp = "Std"

$pwr_hp = "pwr"

$dev_hp = "dev"

#VM Size

$pwr_dev_size = "Standard_D2as_v4"

$std_size = "Standard_DS1_v2"

#Application Group

$Std_ap = "Prd-EUS2-STDHP-01-DAG"

$pwr_ap = "Prd-EUS2-PWRHP-02-DAG"

$dev_ap = "Prd-EUS2-DEVHP-03-DAG"

#Authentication

Connect-AzAccount -identity

$office_cred = Get-AutomationPSCredential -Name "office_cred"

Connect-AzureAD -credential $office_cred

#********************************************Program Start*******************************************************

#Dynamic System Variables.  (Do not consider making contact with this.)

$vm_creation_limit2 = "Reject"

$registrationToken = ""

$vm_temp = ""

$Hostpool = ""

$Applicationg = ""

$size = ""

$ahl = 0

$Vm_max_count = 0

$credential = New-Object -TypeName System.Management.Automation.PSCredential -ArgumentList $VM_builtin_username, $VM_builtin_user_password

$moduleLocation = "https://wvdportalstorageblob.blob.core.windows.net/galleryartifacts/Configuration_01-19-2023.zip"

#*Display Function

function Error_write {

    $Error_wr = "Error: " + $Error_wr + "__________Exiting"

    Write-Output $Error_wr

    while ($true) {

        Start-Sleep -Seconds 5

        Exit

        Write-Output "Error While exiting 911"

    }

}

function Output_String {

    $Outputs = "`n" + $Outputs + "`n"

    Write-Output $Outputs

    $Outputs = "";

}

#*Office License check and assign Function

function office_task {

    function user_license_check {

        $script:User_info = $userlist | Where-Object { $_.UserPrincipalName -eq $email }

        $User_info_lic = Get-AzureADUserLicenseDetail -ObjectId $User_info.ObjectId

        $script:User_info_lic_new = $User_info_lic | Where-Object { $_.SkuPartNumber -eq $License_book.Value }

    }

    $userlist = Get-AzureADUser -All $true

    if ($License.StartsWith("Already Have License")) {

        $pattern = "(?<=License_)(.+)$"

        $License = $License | Select-String -Pattern $pattern | ForEach-Object { $_.Matches.Value }

        $ahl = 1

    }

    #Library Function.

    $automation_library_array = Get-AzAutomationVariable -ResourceGroupName $ResourceGroup -AutomationAccountName $AutomationAccount

    $License_book = $automation_library_array | Where-Object { $_.Name -eq $License }

    if (-not $License_book) {

        $Error_wr = "Unable to find the license in the Automation Library. Please check."

        Error_write

    }

    if ($userlist.UserPrincipalName -contains $email) {

        if ($Newid -eq "Yes") {

            $Error_wr = "The user already exists in the tenant."

            Error_write

        }

        user_license_check

    }

    else {

        if ($Newid -eq "No") {

            $Error_wr = "The user does not exist in the tenant."

            Error_write

        }

        #Empty Parameter Check

        $parameter_process = @("fname", "lname")

        for ($i = 0; $i -lt $parameter_process.Length; $i++) {

            $varValue = Get-Variable -Name $parameter_process[$i] -ValueOnly

            if ($varValue.Length -eq 0) {

                $Error_wr = "The provided parameter: " + $parameter_process[$i] + " is empty. Please ensure to review it."

                Error_write

            }

        }

    }

    if ($User_info_lic_new) {

        $Outputs = "Already having a $License license, the license assignment process has been skipped."

        Output_String

        $vm_creation_limit2 = "Apporved"  #*  Vm_Creation

        Vm_Creation

    }

    else {

        if ($ahl -eq 1) {

            $Error_wr = "The mentioned user does not have a $License license."

            Error_write

        }

        $tenent_skulist_raw = Get-AzureADSubscribedSku

        $tenent_skulist = $tenent_skulist_raw | Where-Object { $_.SkuPartNumber -eq $License_book.Value }

        if (-not $tenent_skulist) {

            $Error_wr = "The mentioned license does not exist in the tenant, or check the License SKU name in the Automation Library."

            Error_write

        }

        if (($tenent_skulist.PrepaidUnits.Enabled - $tenent_skulist.ConsumedUnits) -lt 1) {

            $Error_wr = "The mentioned license is not available to assign. We need to procure the license before it can be assigned."

            Error_write

        }

        #*User Creation

        if ($Newid -eq "Yes") {

            $Outputs = "New user creation has started."

            Output_String

            #Password Generator

            $password = ""

            $validChars = @("abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ", "0123456789", "@#$%&*_?")

            $random = New-Object System.Random

            while ($password.Length -ne 12) {

                $raw = $validChars[$random.Next(0, 4)]

                $password += $raw[$random.Next(0, $validChars.Length)]

            }

            $Outputs = "`n Credentials:`n UserName: $email `n Password: $password"

            Output_String

            $Dname = $fname + " " + $lname

            $PasswordProfile = New-Object -TypeName Microsoft.Open.AzureAD.Model.PasswordProfile

            $PasswordProfile.Password = $password

            $MailNickName = $email -replace "^(.*?)@.*$", '$1'

            #################################Modification###############################

            $User_info = New-AzureADUser -DisplayName $Dname -GivenName $fname -Surname $lname -PasswordProfile $PasswordProfile -UserPrincipalName $email -AccountEnabled $true -MailNickName $MailNickName -UsageLocation "US"

            #################################Modification###############################

            Start-Sleep -Seconds 5

            if (-not $User_info) {

                $Error_wr = "Unable to create New Mentioned user. Email ID: $email"

                Error_write

            }

        }

        else {

            if ($User_info.GivenName.Length -eq 0 -or $User_info.Surname.Length -eq 0) {

                $Error_wr = "In the specified user profile, either the First Name, the Last Name, or both may be left empty."

                Error_write

            }

            Set-AzureADUser -ObjectId $User_info.ObjectId -UsageLocation "US"

        }

        #################################Modification###############################

        $Assign_License = New-Object -TypeName Microsoft.Open.AzureAD.Model.AssignedLicense

        $Assign_License.SkuId = $tenent_skulist.SkuId

        $Assign_Licenses = New-Object -TypeName Microsoft.Open.AzureAD.Model.AssignedLicenses

        $Assign_Licenses.AddLicenses = $Assign_License

        Set-AzureADUserLicense -ObjectId $User_info.ObjectId -AssignedLicenses $Assign_Licenses

        Start-Sleep -Seconds 5

        user_license_check

        if (-not $User_info_lic_new) {

            $Error_wr = "Unable to assign License. Error code: 911."

            Error_write

        }

        else {

            $Outputs = "The mentioned license ($License) has been assigned to user $email."

            Output_String

            $vm_creation_limit2 = "Apporved"

            Vm_Creation  #*  Vm_Creation

        }

        #################################Modification###############################

        $Outputs = $license_status

        Output_String

    }

}

#VM Creation

function Vm_Creation {

    if ($Vm_max_count -eq 0) {

        if ($vm_creation_limit2 -eq "Apporved") {

            $vm_creation_limit2 = "Reject"

            $Vm_max_count = 1

            switch ("$Utype") {

                "Standard" {

                    $Hostpool = $Std_hp

                    $Applicationg = $Std_ap

                    $size = $std_size

                }

                "Developer" {

                    $Hostpool = $dev_hp

                    $Applicationg = $dev_ap

                    $size = $pwr_dev_size

                }

                "Power" {

                    $Hostpool = $pwr_hp

                    $Applicationg = $pwr_ap

                    $size = $pwr_dev_size

                }

                default {

                    $Error_wr = "User type is Invalid Please check."

                    Error_write

                }

            }

            $Outputs = "The Azure Virtual Machine creation has been started"

            Output_String

            #VM Creation

            $script:vm_temp = $fname[0] + $lname

            $VM_status = New-AzVm -ResourceGroupName $g_resourceGroupName -Name $vm_temp -Location $g_Location -VirtualNetworkName $g_Vnet -SubnetName $g_Subnet -ImageName "Win2016Datacenter" -PublicIpAddressName "" -Credential $credential -OpenPorts 3389, 80 -Size $size

            Start-Sleep -Seconds 60

            $Outputs = "VM creation is completed, `n now the VM will join the host pool and domain."

            Output_String

            #Hostpool registration Key generation

            $parameters1 = @{

                HostPoolName      = $hostpool

                ResourceGroupName = $g_resourceGroupName

                ExpirationTime    = (Get-Date).ToUniversalTime().AddHours(2).ToString('yyyy-MM-ddTHH:mm:ss.fffffffZ')

            }

            $registrationToken = New-AzWvdRegistrationInfo @parameters1

            #Hostpool Join

            $avdDscSettings = @{

                Name               = "Microsoft.PowerShell.DSC"

                Type               = "DSC"

                Publisher          = "Microsoft.Powershell"

                TypeHandlerVersion = "2.73"

                SettingString      = "{

            `"modulesUrl`": `"$moduleLocation`",

            `"ConfigurationFunction`": `"Configuration.ps1\\AddSessionHost`",

            `"Properties`": {

                `"hostPoolName`": `"$Hostpool`",

                `"registrationInfoToken`": `"$($registrationToken.Token)`",

                `"aadJoin`": true

            }

        }"

                VMName             = $vm_temp

                ResourceGroupName  = $g_resourceGroupName

                Location           = $g_Location

            }

            Set-AzVMExtension @avdDscSettings

            $domainJoinSettings = @{

                Name                   = "joindomain"

                Type                   = "JsonADDomainExtension"

                Publisher              = "Microsoft.Compute"

                typeHandlerVersion     = "1.3"

                SettingString          = '{

            "name": "'+ $($domain) + '",

            "user": "'+ $($domainUser) + '",

            "restart": "'+ $true + '",

            "options": 3

        }'

                ProtectedSettingString = '{

            "password": "'+ $($domainUser_password) + '"

        }'

                VMName                 = $vm_temp

                ResourceGroupName      = $g_resourceGroupName

                location               = $g_Location

            }

            Set-AzVMExtension @domainJoinSettings

            $Outputs = $VM_status

            Output_String

        }

    }

    else {

        $Error_wr = "VM loop error 911"

        Error_write

    }

    for ($i = 0; $i -lt 100; $i++) {

        $Session_hostname = $vm_temp + "." + $domain

        $Session_hostname_status = Get-AzWvdSessionHost -HostPoolName $hostpool -Name $Session_hostname -ResourceGroupName $g_resourceGroupName

        $Session_hostname_status_allSucceeded = $Session_hostname_status.HealthCheckResult | ForEach-Object { $_.HealthCheckResult -eq "HealthCheckSucceeded" }

        if ($Session_hostname_status_allSucceeded -eq $true) {

            $Outputs = "The VM is joined to Domain and Hostpool."

            Output_String

            break

        }

        Start-Sleep -Seconds 120

    }

    if ($Session_hostname_status_allSucceeded -eq $false) {

        $Error_wr = "Problem Occurred While Domain Join or Hostpool Joining. Please check"

        Error_write

    }

    $parameters_app = @{

        ObjectId           = $User_info.ObjectId

        ResourceName       = $Applicationg

        ResourceGroupName  = $g_resourceGroupName

        RoleDefinitionName = "Desktop Virtualization User"

        ResourceType       = "Microsoft.DesktopVirtualization/applicationGroups"

    }

    New-AzRoleAssignment @parameters_app

    Update-AzWvdSessionHost -HostPoolName $hostpool -Name $Session_hostname -ResourceGroupName $g_resourceGroupName -AssignedUser $email

    if ($dr_allow -eq "Yes") {

        Dr_replication

    }

}

function Dr_replication {

    $VM = Get-AzVM -ResourceGroupName $g_resourceGroupName -Name $vm_temp

    $vault = Get-AzRecoveryServicesVault -ResourceGroupName $DR_ResourceGroup -Name "dr"

    $cache_storage = Get-AzStorageAccount -ResourceGroupName $g_resourceGroupName -Name "cacheaccountnitikesh"

    Set-AzRecoveryServicesAsrVaultContext -Vault $vault # Set RSV

    $Fabric = Get-AzRecoveryServicesAsrFabric

    $PrimaryFabric = $Fabric | Where-Object { $_.FriendlyName -eq "East US" }

    $PrimaryProtContainer = Get-AzRecoveryServicesAsrProtectionContainer -Fabric $PrimaryFabric

    $EusToWusPCMapping = Get-AzRecoveryServicesAsrProtectionContainerMapping -ProtectionContainer $PrimaryProtContainer -Name "eastus-centralus-24-hour-retention-policy"

    $RecoveryRG = Get-AzResourceGroup -Name $DR_ResourceGroup -Location $dr_Location

    #Get ProtectionContaine

    $Fabric = Get-AzRecoveryServicesAsrFabric

    foreach ($s in $Fabric) {

        $ProteionContainer = Get-AzRecoveryServicesAsrProtectionContainer -Fabric $s

        $ProtectionContainerMapping = Get-AzRecoveryServicesAsrProtectionContainerMapping -ProtectionContainer $ProteionContainer

        #$protContainerMapping = Get-AzRecoveryServicesAsrProtectionContainerMapping -ProtectionContainer $PrimprotectionContainer -Name "westeurope-westeurope-24-hour-retention-policy-s"

        $Network = Get-AzRecoveryServicesAsrNetwork -Fabric $s

        $NetworkMap = Get-AzRecoveryServicesAsrNetworkMapping -Network $Network

    }

    #Specify replication properties for each disk of the VM that is to be replicated (create disk replication configuration)

    #OsDisk

    $OSdiskId = $vm.StorageProfile.OsDisk.ManagedDisk.Id

    $RecoveryOSDiskAccountType = $vm.StorageProfile.OsDisk.ManagedDisk.StorageAccountType

    $RecoveryReplicaDiskAccountType = $vm.StorageProfile.OsDisk.ManagedDisk.StorageAccountType

    $OSDiskReplicationConfig = New-AzRecoveryServicesAsrAzureToAzureDiskReplicationConfig -ManagedDisk -LogStorageAccountId $cache_storage.Id `

        -DiskId $OSdiskId -RecoveryResourceGroupId  $RecoveryRG.ResourceId -RecoveryReplicaDiskAccountType  $RecoveryReplicaDiskAccountType `

        -RecoveryTargetDiskAccountType $RecoveryOSDiskAccountType

    if ($vm.StorageProfile.DataDisks) {

        # Data disk

        $datadiskId1 = $vm.StorageProfile.DataDisks[0].ManagedDisk.Id

        $RecoveryReplicaDiskAccountType = $vm.StorageProfile.DataDisks[0].ManagedDisk.StorageAccountType

        $RecoveryTargetDiskAccountType = $vm.StorageProfile.DataDisks[0].ManagedDisk.StorageAccountType

        $DataDisk1ReplicationConfig = New-AzRecoveryServicesAsrAzureToAzureDiskReplicationConfig -ManagedDisk -LogStorageAccountId $cache_storage.Id `

            -DiskId $datadiskId1 -RecoveryResourceGroupId $RecoveryRG.ResourceId -RecoveryReplicaDiskAccountType $RecoveryReplicaDiskAccountType `

            -RecoveryTargetDiskAccountType $RecoveryTargetDiskAccountType

        #Create a list of disk replication configuration objects for the disks of the virtual machine that are to be replicated.

        $diskconfigs = @()

        $diskconfigs += $OSDiskReplicationConfig, $DataDisk1ReplicationConfig

    }

    else {

        $diskconfigs += $OSDiskReplicationConfig

    }

    #Start replication by creating replication protected item. Using a GUID for the name of the replication protected item to ensure uniqueness of name.

    $TempASRJob = New-AzRecoveryServicesAsrReplicationProtectedItem -AzureToAzure -AzureVmId $VM.Id -Name (New-Guid).Guid -ProtectionContainerMapping $EusToWusPCMapping -AzureToAzureDiskReplicationConfiguration $diskconfigs -RecoveryResourceGroupId $RecoveryRG.ResourceId

    Get-AzRecoveryServicesAsrReplicationProtectedItem -ProtectionContainer $PrimaryProtContainer

}

office_task
