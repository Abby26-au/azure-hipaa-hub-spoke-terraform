# ── COMPLIANCE: these settings apply to your WHOLE subscription ──
resource "azurerm_security_center_subscription_pricing" "defender" {
  for_each      = toset(["VirtualMachines", "StorageAccounts", "KeyVaults"])
  tier          = "Standard"
  resource_type = each.value

  # Azure fills in a default subplan. Without this, each plan wants to replace it
  lifecycle {
    ignore_changes = [subplan]
  }
}

# Azure's built-in HIPAA initiative: a scorecard, not a certificate
resource "azurerm_subscription_policy_assignment" "hipaa" {
  name                 = "hipaa-hitech"
  display_name         = "HIPAA HITECH"
  policy_definition_id = "/providers/Microsoft.Authorization/policySetDefinitions/a169a624-5599-4385-a696-c8d643089fab"
  subscription_id      = "/subscriptions/${var.subscription_id}"
  location             = var.location

  identity {
    type = "SystemAssigned"
  }
}
