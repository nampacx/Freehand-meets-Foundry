# Agent guidance

## Purpose and design

This is a demo of how to use [Microsoft FreeHand](https://github.com/microsoft/FreeHand) and connect it to a Microsoft Foundry instance. Keep the repository clearly structured and the setup guide easy to follow for someone starting from scratch.

- Prefer `azd` and sensible defaults to provision and configure as much as possible, minimizing manual steps and changes to files or settings. Automate only where it is safe and supported; clearly explain any unavoidable prerequisites or manual steps.
- Keep the main setup path short, sequential, and copy-pasteable. Put optional alternatives and troubleshooting after it or in linked documentation. Keep commands, defaults, and examples consistent with the actual implementation and upstream FreeHand behavior.
- FreeHand runs locally; this demo currently provisions infrastructure, not an application, Foundry agent, or gateway. Retain the learning-sample caveats around cost and security.

## Layout

- `azure.yaml` selects Bicep and `infra/` as the `azd` template.
- `infra/main.bicep` creates the resource group, calls the module, and exports `azd` outputs; `infra/foundry.bicep` defines the Foundry account, project, and model deployment.
- `infra/main.parameters.json` maps `azd` environment variables to Bicep parameters and defaults.
- `tests/check-template.sh` compiles Bicep and checks template structure and key invariants.
- `docs/connect-freehand.md` covers local FreeHand setup; `README.md` documents provisioning, configuration, and cleanup.

## Setup, build, and checks

Prerequisites for local validation: Azure CLI with the Bicep CLI available (`az bicep`), and Python 3. No Python packages are required.

```bash
# Compile the subscription-scope template without deploying
az bicep build --file infra/main.bicep --stdout > /dev/null

# Run the structural and parameter checks (also compiles the template)
./tests/check-template.sh
```

There is no separate build system, formatter, or lint configuration. Do not describe a cloud deployment as a local test; the check above does not validate Azure quota, regional model availability, or live provisioning.

To provision intentionally, use the README workflow from the repository root:

```bash
azd auth login
az login
azd env new freehand-demo
azd provision
```

Provisioning creates billable Azure resources. Check the README for subscription, region, model quota, and cleanup guidance before running it.

## Conventions and invariants

- Keep Bicep parameter names/defaults synchronized with `infra/main.parameters.json`; the test checks these mappings and selected defaults.
- Preserve the explicit project-before-model dependency in `infra/foundry.bicep`. Serializing account child writes avoids Azure `RequestConflict` errors.
- Keep outputs non-secret. Never put keys, credentials, or other secrets in templates, parameters, outputs, docs, or committed environment files. `.azure` environments and `*.env` files are local state/secrets; do not commit them.
- Changes to resource types, API versions, model defaults, parameter mappings, or outputs should be accompanied by updated documentation and `./tests/check-template.sh` passing.
