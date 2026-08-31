
# Variables

$ResourceGroup_Name = "nnick"          # String "" (Enter Front Door Resource Group Name)
$Frontdoor_Name = "stddoor"            # String "" (Enter Front Door Name)
#________________________________________________________________________
# Note:
#   1) We cannot disable both sides (Primary and DR) at the same time.
#   2) Possible inputs: Enabled, Disabled

$Primary = "Enabled"                   # String ""
$Dr = "Enabled"                        # String ""

#$Primary = "Disabled"                  # String ""
#$Dr = "Disabled"                       # String ""
#___________________________________________________________________________
$DR_sign = "2"                         # String "" (Identity of DR Origins)
$waitingTime = 1                       # Int (Waiting Time in Minutes)


# Starting _________________________________________________________________________________________________________________

$OriginGroup_array = Get-AzFrontDoorCdnOriginGroup -ResourceGroupName $ResourceGroup_Name -ProfileName $Frontdoor_Name

$DR_Origin_array = @()
$Primary_Origin_array = @()
foreach ($OriginGroup in $OriginGroup_array.Name) {

    $Origin_array = Get-AzFrontDoorCdnOrigin -ResourceGroupName $ResourceGroup_Name -ProfileName $Frontdoor_Name -OriginGroupName $OriginGroup

    foreach ($Origin in $Origin_array) {
        if (($Origin.Name).EndsWith($DR_sign)) {
            $DR_Origin_array += [PSCustomObject]@{
                OG_Name = $OriginGroup
                origin  = $Origin.Name
            }
        }
        else {
            $Primary_Origin_array += [PSCustomObject]@{
                OG_Name = $OriginGroup
                origin  = $Origin.Name
            }
        }
    }
}

function Primary_Fn {
    Write-Host "`nWe are in the Primary_Function for the '$Primary' Primary-side Origins"
    foreach ($P_origin in $Primary_Origin_array) {

        Update-AzFrontDoorCdnOrigin -OriginGroupName $P_origin.OG_Name -OriginName $P_origin.origin -ProfileName $Frontdoor_Name -ResourceGroupName $ResourceGroup_Name -EnabledState $Primary
        Start-Sleep -Seconds 1
    }
}


function DisasterRecovery_Fn {

    Write-Host "`nWe are in the DisasterRecovery_Fn for the '$Dr' DR-side Origins"
    foreach ($DR_origin in $DR_Origin_array) {

        Update-AzFrontDoorCdnOrigin -OriginGroupName $DR_origin.OG_Name -OriginName $DR_origin.origin -ProfileName $Frontdoor_Name -ResourceGroupName $ResourceGroup_Name -EnabledState $Dr
        Start-Sleep -Seconds 1

    }
}


function DelayFunction {

    Write-Host "`nWe are in the Waiting Function. We will wait for $waitingTime minutes."

    $waitingTime = $waitingTime * 60
    $a = 0

    While ($a -ne $waitingTime) {

        Start-Sleep -Seconds 1
        Write-Host -NoNewline "."
        $a++

    }
}


function Check_Fn {

    #_________________________________________________________
    # Checking Result

    Write-Host "`nThe result will be visible shortly."

    Start-Sleep -Seconds 10

    $tableData_DR = @()
    $tableData_Main = @()
    $DR_i = 0
    $Main_j = 0

    $OriginGroup_array = Get-AzFrontDoorCdnOriginGroup -ResourceGroupName $ResourceGroup_Name -ProfileName $Frontdoor_Name

    foreach ($OriginGroup in $OriginGroup_array.Name) {
        $Origin_array = Get-AzFrontDoorCdnOrigin -ResourceGroupName nnick -ProfileName stddoor -OriginGroupName $OriginGroup

        foreach ($Origin in $Origin_array) {

            if (($Origin.Name).EndsWith($DR_sign)) {

                $tableData_DR += [PSCustomObject]@{
                    DROS   = ++$DR_i
                    Name   = $Origin.Name
                    Status = $Origin.EnabledState
                }
            }
            else {
                $tableData_Main += [PSCustomObject]@{
                    PROS   = ++$Main_j
                    Name   = $Origin.Name
                    Status = $Origin.EnabledState
                }          
            }
        }
    }
    $tableData_DR | Format-Table -AutoSize
    $tableData_Main | Format-Table -AutoSize
}

#Logic Unit
switch ("$Primary$Dr") {

    "EnabledEnabled" {
        Write-Host "`nAll Front Door origins will be enabled."
        Primary_Fn
        DelayFunction
        DisasterRecovery_Fn
        Check_Fn

    }

    "EnabledDisabled" {
        Write-Host "`nPrimary origins will be enable, and DR origins will be disable."
        Primary_Fn
        DelayFunction
        DisasterRecovery_Fn
        Check_Fn

    }

    "DisabledEnabled" {
        Write-Host "`nPrimary origins will be disable, and DR origins will be enable."
        DisasterRecovery_Fn
        DelayFunction
        Primary_Fn
        Check_Fn

    }

    default {
        Write-Host @"
=====================================================================
* Please check the values of the 'Primary' and 'Secondary' variables.
* We are terminating the code for now. Please review.
---------------------------------------------------------------------
* Possible Errors:
  1) Typo.
  2) Tried to disable both sides' origins at the same time.
---------------------------------------------------------------------
* Note: We cannot disable both sides' origins at the same time.
=====================================================================
"@
    }
}

