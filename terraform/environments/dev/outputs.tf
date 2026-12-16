
output "resource_group_name" {
  value = azurerm_resource_group.main.name
}

output "virtual_network_name" {
  value = azurerm_virtual_network.main.name
}

output "web_subnet_id" {
  value = azurerm_subnet.web.id
}

output "app_subnet_id" {
  value = azurerm_subnet.app.id
}

output "vm_name" {
  value = azurerm_linux_virtual_machine.web.name
}

output "vm_public_ip" {
  value = azurerm_public_ip.web.ip_address
}
