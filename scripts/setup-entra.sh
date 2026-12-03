#!/usr/bin/env bash
# Entra ID (cloud identity): three cloud staff accounts, a group, and a check that MFA is enforced.
# Run in Azure Cloud Shell (Bash):  bash setup-entra.sh
UPN_ME=$(az ad signed-in-user show --query userPrincipalName -o tsv)
DOMAIN=${UPN_ME##*@}
echo "Tenant domain: $DOMAIN"
read -rsp "Temporary password for the cloud users (they must change it at first sign-in): " PW; echo

GROUP="Xotic Staff (Cloud)"
az ad group show -g "$GROUP" -o none 2>/dev/null || az ad group create --display-name "$GROUP" --mail-nickname xotic-staff-cloud -o none

for entry in "Chloe Harris:charris" "James Smith:jsmith" "Jack Hughes:jhughes"; do
  NAME=${entry%%:*}; UPN="${entry##*:}@$DOMAIN"
  az ad user show --id "$UPN" -o none 2>/dev/null || \
    az ad user create --display-name "$NAME" --user-principal-name "$UPN" --password "$PW" --force-change-password-next-sign-in true -o none
  ID=$(az ad user show --id "$UPN" --query id -o tsv)
  az ad group member add --group "$GROUP" --member-id "$ID" -o none 2>/dev/null
  echo "  $UPN  ->  $GROUP"
done
unset PW

echo "-> Security defaults (forces MFA registration for every user):"
az rest --method get --url https://graph.microsoft.com/v1.0/policies/identitySecurityDefaultsEnforcementPolicy --query isEnabled -o tsv 2>/dev/null \
  || echo "  Check in the portal: Microsoft Entra ID > Overview > Properties > Manage security defaults"
