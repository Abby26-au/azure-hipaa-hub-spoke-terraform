# ── AZURE FIREWALL: the one checkpoint all spoke traffic passes ──
resource "azurerm_public_ip" "firewall" {
  name                = "pip-firewall-${var.yourname}"
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_firewall_policy" "hub" {
  name                = "fwpol-hipaa-${var.yourname}"
  resource_group_name = azurerm_resource_group.hub.name
  location            = azurerm_resource_group.hub.location
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_firewall" "hub" {
  name                = "fw-hipaa-${var.yourname}"
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name
  sku_name            = "AZFW_VNet"
  sku_tier            = "Standard"
  firewall_policy_id  = azurerm_firewall_policy.hub.id # attaches the rulebook
  tags                = var.tags

  ip_configuration {
    name                 = "configuration"
    subnet_id            = azurerm_subnet.hub_firewall.id
    public_ip_address_id = azurerm_public_ip.firewall.id
  }
}

resource "azurerm_firewall_policy_rule_collection_group" "main" {
  name               = "rcg-hipaa"
  firewall_policy_id = azurerm_firewall_policy.hub.id
  priority           = 100

  # Network rules are checked first: spokes may never talk to each other
  network_rule_collection {
    name     = "deny-spoke-to-spoke"
    priority = 200
    action   = "Deny"
    rule {
      name                  = "deny-spoke1-to-spoke2"
      source_addresses      = [var.spoke1_address_space]
      destination_addresses = [var.spoke2_address_space]
      protocols             = ["Any"]
      destination_ports     = ["*"]
    }
    rule {
      name                  = "deny-spoke2-to-spoke1"
      source_addresses      = [var.spoke2_address_space]
      destination_addresses = [var.spoke1_address_space]
      protocols             = ["Any"]
      destination_ports     = ["*"]
    }
  }

  # Application rules are the short list of websites spokes may reach
  application_rule_collection {
    name     = "allow-azure-services"
    priority = 300
    action   = "Allow"
    rule {
      name             = "allow-azure-monitor"
      source_addresses = [var.spoke1_address_space, var.spoke2_address_space]
      destination_fqdns = [
        "*.ods.opinsights.azure.com",
        "*.oms.opinsights.azure.com",
        "*.monitoring.azure.com",
      ]
      protocols {
        type = "Https"
        port = 443
      }
    }
    rule {
      name              = "allow-windows-updates"
      source_addresses  = [var.spoke1_address_space, var.spoke2_address_space]
      destination_fqdns = ["*.windowsupdate.microsoft.com", "*.update.microsoft.com"]
      protocols {
        type = "Https"
        port = 443
      }
    }
  }
  # Anything not listed above is denied by Azure Firewall automatically
}
