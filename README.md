# HIPAA-Aligned Hub and Spoke Network on Azure

A Terraform lab that keeps clinical and analytics workloads on separate networks and sends traffic leaving each one through Azure Firewall.

**Video walkthrough:** [Watch the demo on Loom](https://www.loom.com/share/58106c14f7934923944b706a3acb4b57)

**Tested result:** a server in the clinical network kept trying to reach the analytics network. The firewall logs recorded 115 denied entries for that path, while an approved update site was allowed.

> This lab is HIPAA-**aligned**, not HIPAA-compliant. It covers some technical safeguards only. No patient data was used.

## Architecture

![Color architecture diagram: two spokes that meet only at the firewall in the hub](images/architecture.png)

| Part | Job |
|---|---|
| Hub network | Holds the shared security services |
| Spoke 1 (clinical) | Would hold patient data |
| Spoke 2 (analytics) | Would hold de-identified data |
| Peering | Connects each spoke to the hub, and never to each other |
| Route tables | Send traffic leaving a spoke to the firewall |
| Azure Firewall | Denies spoke-to-spoke traffic and allows a short list of websites |
| Network security groups | Guard all four spoke subnets as a second layer |
| Bastion | Admin access with no public IP on servers |
| Key Vault | Role-based access, network access denied by default |
| Log Analytics | Keeps firewall and Key Vault logs for 90 days |

## Business value

- **Smaller blast radius:** a problem in one spoke has no direct path to the other.
- **Audit evidence:** allowed and denied traffic can be searched.
- **Less repeated work:** new workloads can share the same firewall, logs and admin access.
- **Repeatable:** the network is code, so it can be reviewed and rebuilt.

## Files

| File | Builds |
|---|---|
| `hub.tf` | Hub network, Bastion, Key Vault |
| `firewall.tf` | Azure Firewall and its rules |
| `spoke1.tf`, `spoke2.tf` | Each spoke's network, security groups, routes and peering |
| `monitoring.tf` | Log Analytics, audit storage, diagnostic settings, flow logs |
| `compliance.tf` | Defender plans and the HIPAA policy initiative |
| `test-vm.tf` | Optional VM that creates test traffic |
| `variables.tf`, `outputs.tf`, `providers.tf` | Inputs, results and provider versions |
| `terraform.tfvars.example` | Sample settings. Copy it to `terraform.tfvars` |

## Cost warning

Expect about **$1.60 an hour** while this runs, mostly Azure Firewall. It also turns on paid Defender plans for the **whole subscription** until you destroy it. Destroy it the same day.

## Deploy

You need Terraform 1.5 or newer, the Azure CLI, and the Owner role on a subscription. Commands are for Windows PowerShell.

**1. Add your settings.** Git ignores `terraform.tfvars`.

```powershell
az login
Copy-Item terraform.tfvars.example terraform.tfvars   # then edit it
```

**2. Check that Network Watcher exists in your region.** The flow logs need it.

```powershell
az network watcher list --query "[?location=='eastus2'].{Name:name, Group:resourceGroup}" -o table
```

If nothing prints, create it:

```powershell
if ((az group exists --name NetworkWatcherRG) -eq "false") { az group create --name NetworkWatcherRG --location eastus2 }
az network watcher configure --resource-group NetworkWatcherRG --locations eastus2 --enabled true
```

**3. Plan and build.** The plan should say 54 to add.

```powershell
terraform init
terraform validate
terraform plan -var="enable_test_vm=true" -out lab.tfplan
terraform apply lab.tfplan
```

## Prove it works

Wait 10 to 15 minutes, open the Log Analytics workspace, and run this KQL query:

```kusto
union AZFWNetworkRule, AZFWApplicationRule
| where TimeGenerated > ago(1h)
| extend Destination = iff(isempty(Fqdn), DestinationIp, Fqdn)
| summarize Tries = count() by Destination, Action, Rule
| order by Tries desc
```

![Firewall logs: spoke-to-spoke denied, approved site allowed](images/10-firewall-deny-allow.png)

| Destination | Result | Why |
|---|---|---|
| 10.2.1.4 (Spoke 2) | Deny | Rule `deny-spoke1-to-spoke2` |
| example.com | Deny | Not on the approved list |
| fe2.update.microsoft.com | Allow | Rule `allow-windows-updates` |

"Tries" counts log entries, including retries from my own test VM.

![Route points to the firewall and both peerings are connected](images/09-route-and-peerings.png)

## Problems solved

**1. The VM size was not available.** `Standard_B1s` wasn't offered to my subscription in East US 2, and the B sizes that were offered had zero quota. I checked both before starting any charges and chose `Standard_E2bs_v5`.

![VM sizes and quota](images/03-vm-size-check.png)

**2. One flow log failed with `InternalServerError`.** The two spoke flow logs used the same settings and worked, so I removed only the failed one and built it again.

![Flow log states](images/06-flow-log-states.png)

**3. A plan wanted to destroy 3 Defender settings.** Azure had set a default `subplan` that the code didn't list. I added `ignore_changes = [subplan]`, and the next plan showed 0 to destroy.

![Unexpected replacement in the plan](images/07-plan-surprise.png)

**4. Destroy stopped on leftovers.** Traffic analytics had created two items that Terraform didn't track. I removed them and ran destroy again.

![Destroy blocked by leftover resources](images/14-destroy-leftovers.png)

## HIPAA policy results

![HIPAA HITECH initiative results](images/12-hipaa-policy.png)

Azure's initiative flagged 20 policies across 41 controls. I use that as a gap list, not a score to hide.

## What I learned

- A successful build is not proof. The logs showed what the firewall actually did.
- Peering alone doesn't send traffic through a firewall. The route table does.
- Deny by default also blocked the test VM's Ubuntu update site. In production I would approve the updates each server needs.
- Reading the plan every time catches surprises before they happen.

## Known limits

- No private endpoints, customer-managed keys or SQL encryption
- Logs are kept for 90 days. A real environment may need much longer
- Key Vault purge protection is off so the lab can be removed. Set `purge_protection = true` in production
- Terraform state is local. A team should use an encrypted remote backend
- The firewall is not spread across availability zones

## Clean up

```powershell
terraform destroy -var="enable_test_vm=true"
```

If it stops because the hub group still contains `NWTA-...` items, remove them and run destroy again. Replace `YOURNAME` with your own value.

```powershell
az resource list -g rg-hipaa-hub-YOURNAME --resource-type Microsoft.Insights/dataCollectionRules --query "[].id" -o tsv | ForEach-Object { az resource delete --ids $_ }
az resource list -g rg-hipaa-hub-YOURNAME --resource-type Microsoft.Insights/dataCollectionEndpoints --query "[].id" -o tsv | ForEach-Object { az resource delete --ids $_ }
terraform destroy -var="enable_test_vm=true"
```

Then confirm that nothing is left:

```powershell
az group list --query "[?starts_with(name, 'rg-hipaa')].name" -o tsv
az security pricing list --query "value[?pricingTier=='Standard'].name" -o tsv
terraform state list
```

![Final check: no lab groups, no policy, no tracked resources](images/16-nothing-left.png)

## Author

Abby Shawkat. Built from a guided lab. The lab code was corrected with AI assistance, and I deployed, tested, troubleshot and removed it.
