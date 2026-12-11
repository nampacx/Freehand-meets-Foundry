# Run with: pwsh -NoProfile -File tests/check-key-helper.ps1
$ErrorActionPreference = 'Stop'
$helper = Join-Path $PSScriptRoot '../scripts/set-azure-openai-key.ps1'
$env:AZURE_OPENAI_API_KEY = 'old-key'

# Mock the CLIs without accessing Azure or using a real key.
function global:azd {
    param($command, $action, $name)
    if ($command -ne 'env' -or $action -ne 'get-value') { throw 'Unexpected azd arguments' }
    $global:LASTEXITCODE = 0
    switch ($name) {
        'AZURE_SUBSCRIPTION_ID' { $value = 'subscription-id'; $failure = 'subscription' }
        'AZURE_RESOURCE_GROUP'  { $value = 'resource-group';  $failure = 'group' }
        'AZURE_FOUNDRY_NAME'    { $value = 'foundry-name';    $failure = 'name' }
        default { throw 'Unexpected azd value' }
    }
    if ($env:MOCK_FAILURE -eq $failure) { $global:LASTEXITCODE = 1; return }
    return $value
}
function global:az {
    $expected = @('cognitiveservices', 'account', 'keys', 'list', '--subscription',
        'subscription-id', '--resource-group', 'resource-group', '--name', 'foundry-name',
        '--query', 'key1', '-o', 'tsv')
    if (($args -join '|') -ne ($expected -join '|')) { throw 'Unexpected az arguments' }
    $global:LASTEXITCODE = 0
    if ($env:MOCK_FAILURE -eq 'az') { $global:LASTEXITCODE = 1; return }
    if ($env:MOCK_FAILURE -eq 'empty') { return }
    return 'mock-secret'
}

try {
    $env:MOCK_FAILURE = ''
    $output = @(& $helper)
    if ($output.Count -ne 0) { throw 'Helper unexpectedly produced output' }
    if ($env:AZURE_OPENAI_API_KEY -ne 'mock-secret') { throw 'Key not set on success' }
    if ([System.Environment]::GetEnvironmentVariable('AZURE_OPENAI_API_KEY', 'Process') -ne 'mock-secret') {
        throw 'Key not set in process environment'
    }
    foreach ($failure in @('subscription', 'group', 'name', 'az', 'empty')) {
        $env:AZURE_OPENAI_API_KEY = 'old-key'
        $env:MOCK_FAILURE = $failure
        $failed = $false
        try { & $helper } catch { $failed = $true }
        if (-not $failed) { throw "Helper unexpectedly succeeded: $failure" }
        if ($env:AZURE_OPENAI_API_KEY -ne 'old-key') { throw "Key changed on failure: $failure" }
    }
    Write-Host 'PowerShell key helper: success and failure cases OK'
} finally {
    Remove-Item Function:azd, Function:az -ErrorAction SilentlyContinue
    Remove-Item Env:MOCK_FAILURE, Env:AZURE_OPENAI_API_KEY -ErrorAction SilentlyContinue
}
