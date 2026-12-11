# Run in the current PowerShell session from the repository root.
# The process environment is updated only after all lookups succeed.
function Get-AzdValue([string] $Name) {
    $value = & azd env get-value $Name
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace("$value")) {
        throw "Could not read $Name from the selected azd environment."
    }
    return "$value".Trim()
}

$subscription = Get-AzdValue 'AZURE_SUBSCRIPTION_ID'
$resourceGroup = Get-AzdValue 'AZURE_RESOURCE_GROUP'
$resourceName = Get-AzdValue 'AZURE_FOUNDRY_NAME'
$key = & az cognitiveservices account keys list `
    --subscription $subscription `
    --resource-group $resourceGroup `
    --name $resourceName `
    --query key1 -o tsv
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace("$key")) {
    throw 'Could not retrieve the Foundry resource key; the existing environment key was not changed.'
}
$env:AZURE_OPENAI_API_KEY = "$key".Trim()
