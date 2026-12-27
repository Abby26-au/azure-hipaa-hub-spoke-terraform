# ── OPTIONAL PROOF: a VM in Spoke 1 that tries three trips every minute ──
# Switch on with: terraform apply -var="enable_test_vm=true"
resource "random_password" "vm" {
  count            = var.enable_test_vm ? 1 : 0
  length           = 24
  min_lower        = 2
  min_upper        = 2
  min_numeric      = 2
  min_special      = 2
  override_special = "!#%*-_"
}

resource "azurerm_network_interface" "test" {
  count               = var.enable_test_vm ? 1 : 0
  name                = "nic-test-${var.yourname}"
  location            = azurerm_resource_group.spoke1.location
  resource_group_name = azurerm_resource_group.spoke1.name
  tags                = var.tags

  # Required by the Ebsv5 VM family
  accelerated_networking_enabled = true

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.spoke1_app.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_linux_virtual_machine" "test" {
  count                           = var.enable_test_vm ? 1 : 0
  name                            = "vm-test-${var.yourname}"
  location                        = azurerm_resource_group.spoke1.location
  resource_group_name             = azurerm_resource_group.spoke1.name
  size                            = var.test_vm_size
  admin_username                  = "labadmin"
  admin_password                  = random_password.vm[0].result
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.test[0].id]
  tags                            = var.tags

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  # Trip 1: Spoke 2 (blocked). Trip 2: a random website (blocked). Trip 3: approved site (allowed).
  custom_data = base64encode(<<-CLOUDINIT
    #cloud-config
    write_files:
      - path: /etc/cron.d/traffic-test
        permissions: "0644"
        content: |
          * * * * * root curl -s -m 5 -o /dev/null http://10.2.1.4
          * * * * * root curl -s -m 5 -o /dev/null https://example.com
          * * * * * root curl -s -m 5 -o /dev/null https://fe2.update.microsoft.com
  CLOUDINIT
  )

  depends_on = [
    azurerm_subnet_route_table_association.spoke1_app,
    azurerm_subnet_network_security_group_association.spoke1_app,
    azurerm_firewall_policy_rule_collection_group.main,
    azurerm_virtual_network_peering.spoke1_to_hub,
    azurerm_virtual_network_peering.hub_to_spoke1,
  ]
}
