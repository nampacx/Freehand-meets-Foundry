#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
az bicep build --file infra/main.bicep --stdout > "$tmp"
python3 - "$tmp" <<'PY'
import json
import sys

with open(sys.argv[1]) as f:
    template = json.load(f)
with open('infra/main.parameters.json') as f:
    parameters = json.load(f)['parameters']
assert set(parameters) == set(template['parameters'])
for name, value, env in (
    ('modelName', 'gpt-6.1-terra', 'AZURE_OPENAI_MODEL_NAME'),
    ('modelVersion', '2026-10-26', 'AZURE_OPENAI_MODEL_VERSION'),
    ('modelDeploymentName', 'gpt-6.1-terra', 'AZURE_OPENAI_DEPLOYMENT_NAME'),
):
    assert template['parameters'][name]['defaultValue'] == value
    assert parameters[name]['value'] == '${' + env + '=' + value + '}'
assert template['parameters']['modelCapacity']['defaultValue'] == 240
assert parameters['modelCapacity']['value'] == '${AZURE_OPENAI_MODEL_CAPACITY=240}'
assert {'AZURE_RESOURCE_GROUP', 'AZURE_FOUNDRY_NAME', 'AZURE_OPENAI_DEPLOYMENT'} <= set(template['outputs'])
module = next(r for r in template['resources'] if r['type'] == 'Microsoft.Resources/deployments')
resources = module['properties']['template']['resources']
types = {r['type'] for r in resources}
assert {'Microsoft.CognitiveServices/accounts', 'Microsoft.CognitiveServices/accounts/projects',
        'Microsoft.CognitiveServices/accounts/deployments'} <= types
project = next(r for r in resources if r['type'] == 'Microsoft.CognitiveServices/accounts/projects')
model = next(r for r in resources if r['type'] == 'Microsoft.CognitiveServices/accounts/deployments')
# Child writes must be ordered account -> project -> model, not just share a parent.
account_id = "[resourceId('Microsoft.CognitiveServices/accounts', parameters('foundryName'))]"
project_id = "[resourceId('Microsoft.CognitiveServices/accounts/projects', parameters('foundryName'), parameters('projectName'))]"
assert account_id in project.get('dependsOn', []), 'Project must wait for the account'
assert project_id in model.get('dependsOn', []), 'Model must wait for the project to avoid RequestConflict'
assert not any('key' in output.lower() for output in template['outputs'])
print('Template structure and non-secret outputs OK')
PY
