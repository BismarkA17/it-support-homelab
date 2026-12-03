#!/usr/bin/env bash
# Builds LAPTOP-001 (the staff PC), joins it to corp.xotic.local and lets domain staff RDP in.
# Run in Azure Cloud Shell (Bash) while DC01 is running:  bash deploy-laptop.sh
# Free-trial subscriptions often hit "SkuNotAvailable", so it tries several sizes in both UK regions.
# A Windows Server VM stands in as the staff PC (free trials can't deploy Windows 11 images).
RG=rg-homelab; NAME=LAPTOP-001; ADMIN_USER=xoticadmin; IMAGE=Win2022Datacenter
SIZES="Standard_B2s Standard_B2ms Standard_B2als_v2 Standard_B2as_v2 Standard_D2as_v5 Standard_D2s_v5 Standard_DS1_v2"

read -rsp "Password for XOTIC\\xoticadmin (also used as LAPTOP-001's local admin password): " PW; echo

cleanup() { az network nic delete -g $RG -n ${NAME}VMNic -o none 2>/dev/null
            az network public-ip delete -g $RG -n ${NAME}PublicIP -o none 2>/dev/null; }
built=""
for LOC in uksouth ukwest; do
  if [[ $LOC == uksouth ]]; then VNET=vnet-xotic; SUB=snet-office; else VNET=vnet-xotic-branch; SUB=snet-branch; fi
  for SIZE in $SIZES; do
    echo "-> Trying $SIZE in $LOC ..."
    if az vm create -g $RG -n $NAME -l $LOC --image $IMAGE --size $SIZE --vnet-name $VNET --subnet $SUB \
         --nsg "" --public-ip-sku Standard --admin-username $ADMIN_USER --admin-password "$PW" -o none 2>/tmp/vmerr.txt; then
      built="$SIZE in $LOC"; break 2
    fi
    echo "   failed: $(grep -oE 'SkuNotAvailable|QuotaExceeded|OperationNotAllowed|[A-Za-z]+Error' /tmp/vmerr.txt | head -1)"
    cleanup
  done
done
[[ -z $built ]] && { echo "No size available right now. Try again later or in another region."; exit 1; }
echo "-> Built $built"

echo "-> Joining corp.xotic.local (OU=Computers,OU=Xotic)"
az vm run-command invoke -g $RG -n $NAME --command-id RunPowerShellScript --parameters "p=$PW" --scripts '
param([string]$p)
$c = New-Object PSCredential("XOTIC\xoticadmin", (ConvertTo-SecureString $p -AsPlainText -Force))
Add-Computer -DomainName corp.xotic.local -OUPath "OU=Computers,OU=Xotic,DC=corp,DC=xotic,DC=local" -Credential $c -Force
' --query "value[].message" -o tsv
unset PW
az vm restart -g $RG -n $NAME -o none

echo "-> Allowing domain staff to sign in over RDP"
az vm run-command invoke -g $RG -n $NAME --command-id RunPowerShellScript \
  --scripts 'net localgroup "Remote Desktop Users" "XOTIC\Domain Users" /add; (Get-CimInstance Win32_ComputerSystem).Domain' \
  --query "value[].message" -o tsv

az vm auto-shutdown -g $RG -n $NAME --time 2300 -o none
az vm list -g $RG -d --query "[].{VM:name, PublicIP:publicIps, PrivateIP:privateIps, State:powerState}" -o table
echo "Sign in to LAPTOP-001 with RDP as a staff member, e.g. XOTIC\\charris"
