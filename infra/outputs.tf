# TODO 4: output the public URL of your app, so CI can run the smoke test against it.
#   output "app_url" {
#     value = "https://${azurerm_container_app.api.ingress[0].fqdn}"
#   }

output "resource_group" {
  value = azurerm_resource_group.lab.name
}

output "app_url" {
  value = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}
