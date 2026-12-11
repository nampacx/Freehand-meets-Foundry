# FreeHand meets Microsoft Foundry 🤝

![FreeHand successfully connected to Microsoft Foundry](assets/foundry.jpeg)

Want to try [Microsoft FreeHand](https://github.com/microsoft/FreeHand) with a model hosted in Microsoft Foundry? This little starter takes care of the Azure infrastructure, so you can spend less time clicking around and more time experimenting.

It provisions:

- An Azure resource group and Microsoft Foundry resource (`AIServices`)
- A Foundry project
- An Azure OpenAI model deployment for FreeHand's Azure OpenAI Responses API connection
- Handy, non-secret `azd` outputs with the resource, project, endpoint, and deployment names

**A quick reality check:** FreeHand runs on your computer; it is not deployed to Azure. This project creates infrastructure only—no FreeHand app, Foundry agent, or gateway. You’ll connect FreeHand to the model endpoint on the Foundry resource (not the project endpoint).

> 💸 This is a learning sample, not a production security baseline. It enables public network access and API keys, and Azure resources and model usage can incur charges. The default deployment is `gpt-6.1-terra`. Check availability, quota, and pricing before provisioning—surprise bills are not a fun demo feature.

## Before you begin

You’ll need:

- An Azure subscription with permission to create resource groups, Foundry resources, and model deployments (for example, Contributor at subscription scope). Your Azure policy must allow public access and local/key authentication. Register `Microsoft.CognitiveServices` if needed.
- A region that supports `gpt-6.1-terra` version `2026-10-26` as a `GlobalStandard` deployment, with enough quota. Availability and quota vary by subscription and region; check [model availability](https://learn.microsoft.com/azure/foundry/openai/concepts/models) and [quotas](https://learn.microsoft.com/azure/foundry/openai/quotas-limits). Global deployments may process requests outside the resource's region; see [deployment types](https://learn.microsoft.com/azure/foundry/foundry-models/concepts/deployment-types).
- [Azure Developer CLI (`azd`)](https://learn.microsoft.com/azure/developer/azure-developer-cli/install-azd), [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli), and Git.
- A supported computer for FreeHand: macOS, Linux, or WSL2. See FreeHand's [installation guide](https://github.com/microsoft/FreeHand#install).

## Provision the Azure resources

From a terminal, run:

```bash
git clone https://github.com/nampacx/Freehand-meets-Foundry.git
cd Freehand-meets-Foundry
azd auth login
az login
azd env new freehand-demo
azd provision
```

Choose your subscription and a supported Azure region when prompted. `azd provision` builds the infrastructure and deploys `gpt-6.1-terra`; there’s no application deployment hiding around the corner.

> **Already have an `azd` environment?** Its saved settings override the defaults. Before provisioning, check `azd env get-values` and update any old `AZURE_OPENAI_MODEL_NAME`, `AZURE_OPENAI_MODEL_VERSION`, or `AZURE_OPENAI_DEPLOYMENT_NAME` values.

## Connect FreeHand 🔌

1. Install FreeHand locally (Python 3.10+ required):

   ```bash
   python3 -m pip install --user freehand-ai
   ```

2. From the repository directory, retrieve the key into your current bash or zsh shell:

   ```bash
   source ./scripts/set-azure-openai-key.sh
   ```

   The script uses the selected `azd` environment and subscription. It requires Azure CLI login and `Microsoft.CognitiveServices/accounts/listKeys/action` permission. Disable shell tracing (`set +x`) first, since tracing can expose secrets. The key is not displayed or stored in `azd`; it is inherited by programs started from this shell. Repeat in each new shell or after rotating the key, and run `unset AZURE_OPENAI_API_KEY` when finished.

   For a PowerShell session, use the equivalent helper instead:

   ```powershell
   .\scripts\set-azure-openai-key.ps1
   ```

   On Windows, use the bash helper **inside WSL2** for the FreeHand steps below; a key set in Windows PowerShell is not automatically available in WSL. See the [PowerShell helper notes](docs/connect-freehand.md#powershell-key-helper).

3. Save the non-secret endpoint and deployment names, then test from a trusted, disposable directory:

   ```bash
   AZURE_OPENAI_ENDPOINT="$(azd env get-value AZURE_OPENAI_ENDPOINT)"
   AZURE_OPENAI_DEPLOYMENT="$(azd env get-value AZURE_OPENAI_DEPLOYMENT)"
   mkdir -p ~/freehand-foundry-test
   cd ~/freehand-foundry-test
   freehand --provider openai-responses \
     --api-base "$AZURE_OPENAI_ENDPOINT" \
     --api-key-env AZURE_OPENAI_API_KEY \
     --model "$AZURE_OPENAI_DEPLOYMENT" \
     -p 'Reply with exactly: Foundry connection works.'
   ```

   A successful response means you’re connected! 🎉 Run the same command without `-p` and its prompt for an interactive session. A nonempty environment key takes precedence over a saved FreeHand key.

> **Safety:** FreeHand has no sandbox or command approval; model-generated commands run with your user's permissions and can access files and credentials. Use an isolated container or VM for untrusted work. See the [security model](https://github.com/microsoft/FreeHand/blob/main/docs/security.md).

For alternatives, including viewing a key with Azure CLI, saved FreeHand login, and troubleshooting, see **[Connect FreeHand to Foundry](docs/connect-freehand.md)**.

## Make it yours (optional)

### Switch an existing environment to GPT-6.1 Terra

If your environment still has GPT-4.1 overrides, select it and set all three values explicitly:

```bash
azd env select freehand-demo
azd env set AZURE_OPENAI_MODEL_NAME gpt-6.1-terra
azd env set AZURE_OPENAI_MODEL_VERSION 2026-10-26
azd env set AZURE_OPENAI_DEPLOYMENT_NAME gpt-6.1-terra
azd provision
```

The defaults use `GlobalStandard` and capacity `240` (240,000 tokens per minute). Check support and quota in your region; adjust the SKU or capacity if needed. Renaming a deployment can leave the old GPT-4.1 deployment behind, so check the portal and remove it when it’s no longer needed. Then [configure FreeHand](docs/connect-freehand.md#3-get-a-resource-key-and-connect) and start a fresh session.

### Choose another OpenAI model

Before provisioning, set the model, version, deployment name, SKU, and capacity to values supported by your subscription and region. The model must support the [Responses API](https://learn.microsoft.com/azure/foundry/openai/how-to/responses). For example, to change just the deployment name:

```bash
azd env set AZURE_OPENAI_DEPLOYMENT_NAME my-model
azd provision
```

Optional settings are `AZURE_OPENAI_MODEL_NAME` (default `gpt-6.1-terra`), `AZURE_OPENAI_MODEL_VERSION` (`2026-10-26`), `AZURE_OPENAI_MODEL_SKU` (`GlobalStandard`), and `AZURE_OPENAI_MODEL_CAPACITY` (`240`, or 240,000 tokens per minute). Set them with `azd env set` **before** provisioning. Changing a model or deployment name later may require deleting the existing deployment and can cause downtime or leave an old deployment behind; check Azure and remove unused deployments. Claude is a separate optional path in the connection guide, not a valid value for these OpenAI model settings.

### Increase model throughput

The default capacity is 240,000 tokens per minute (240 units of 1,000 TPM). To explicitly set that value in an existing environment:

```bash
azd env set AZURE_OPENAI_MODEL_CAPACITY 240
azd provision
```

Choose a capacity that fits the quota for your model, deployment type, region, and subscription. Higher capacity can increase usage charges; it is **not** a spending cap. See [Azure OpenAI quotas and limits](https://learn.microsoft.com/azure/foundry/openai/quotas-limits).

## Clean up when you’re done 🧹

```bash
azd down
```

Confirm the deletion. This removes the resource group and **everything in it**, including anything you added manually—so keep unrelated resources elsewhere. Foundry resources may be soft-deleted; see [Azure AI services cleanup guidance](https://learn.microsoft.com/azure/ai-services/recover-purge-resources) if you need to permanently purge them. Check the portal for remaining resources and charges. To remove the local `azd` environment too:

```bash
azd env remove freehand-demo
```