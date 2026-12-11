targetScope = 'subscription'

@description('Name of the azd environment; used to tag resources.')
param environmentName string

@description('Azure region for the resource group and Foundry resource.')
param location string

@description('Azure OpenAI model to deploy. Check availability and quota in the chosen region.')
param modelName string = 'gpt-6.1-terra'

@description('Azure OpenAI model version.')
param modelVersion string = '2026-10-26'

@description('Name clients use to call the model deployment.')
param modelDeploymentName string = 'gpt-6.1-terra'

@description('Model deployment SKU. GlobalStandard may process requests in any supported geography.')
param modelSkuName string = 'GlobalStandard'

@minValue(1)
@description('Model deployment capacity in thousands of tokens per minute (subject to quota).')
param modelCapacity int = 240

var resourceToken = uniqueString(subscription().id, environmentName, location)
var foundryName = 'fh-foundry-${resourceToken}'
var projectName = 'freehand-project'

resource resourceGroup 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: 'rg-freehand-${resourceToken}'
  location: location
  tags: {
    'azd-env-name': environmentName
  }
}

module foundry './foundry.bicep' = {
  name: 'foundry'
  scope: resourceGroup
  params: {
    location: location
    foundryName: foundryName
    projectName: projectName
    environmentName: environmentName
    modelName: modelName
    modelVersion: modelVersion
    modelDeploymentName: modelDeploymentName
    modelSkuName: modelSkuName
    modelCapacity: modelCapacity
  }
}

output AZURE_RESOURCE_GROUP string = resourceGroup.name
output AZURE_FOUNDRY_NAME string = foundryName
output AZURE_FOUNDRY_PROJECT_NAME string = projectName
output AZURE_FOUNDRY_PROJECT_ENDPOINT string = foundry.outputs.projectEndpoint
output AZURE_OPENAI_ENDPOINT string = 'https://${foundryName}.openai.azure.com/openai/v1'
output AZURE_OPENAI_DEPLOYMENT string = modelDeploymentName
