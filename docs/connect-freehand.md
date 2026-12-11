# Connect FreeHand to Microsoft Foundry 🔌

This guide connects a local copy of [Microsoft FreeHand](https://github.com/microsoft/FreeHand) to the Foundry resource and `gpt-6.1-terra` deployment created by `azd provision` (unless you chose another model).

This sets up FreeHand on your computer; it does **not** create a Foundry agent. FreeHand's Azure presets and CLI may change, so check the [FreeHand repository](https://github.com/microsoft/FreeHand) if a command looks different on your version.

## 1. Install FreeHand

On macOS, Linux, or Linux under WSL2, install Python 3.10+ and run:

```bash
python3 -m pip install --user freehand-ai
freehand --help
```

If `freehand` isn’t on your `PATH`, try the [upstream installation options](https://github.com/microsoft/FreeHand#install). Use a FreeHand version whose `freehand login --help` lists both `azure` and `azure-claude`.

## 2. Find your Foundry resource and deployment

From the repository directory, select the environment you provisioned and retrieve its outputs:

```bash
azd env select freehand-demo
azd env get-value AZURE_FOUNDRY_NAME
azd env get-value AZURE_OPENAI_DEPLOYMENT
azd env get-value AZURE_OPENAI_ENDPOINT
```

`AZURE_FOUNDRY_NAME` is the **resource name**—not the project name, resource group, endpoint URL, model name, or subscription. The deployment name is the model identifier Azure expects. By default, it’s `gpt-6.1-terra`; if you customized it, use the value printed above instead.

If Azure CLI is using a different subscription, select the provisioned one before using the key-display command below (the Option A helper selects it explicitly):

```bash
az account set --subscription <subscription-id>
```

## 3. Get a resource key and connect

Choose one of the methods below to configure FreeHand. Option A retrieves the key directly into your shell without displaying it. For Option B, copy a key from the **Foundry resource** (not the project) in the [Azure portal](https://portal.azure.com/) under **Keys and Endpoint**. Alternatively, someone with `Microsoft.CognitiveServices/accounts/listKeys/action` permission can retrieve one with Azure CLI. Heads-up: this prints the key in your terminal, so be mindful of scrollback and recordings.

```bash
az cognitiveservices account keys list \
  --resource-group "$(azd env get-value AZURE_RESOURCE_GROUP)" \
  --name "$(azd env get-value AZURE_FOUNDRY_NAME)" \
  --query key1 -o tsv
```

### Option A: Use an environment variable

From the repository directory, you can retrieve the key directly into your current bash or zsh shell using the selected `azd` environment:

```bash
source ./scripts/set-azure-openai-key.sh
```

This requires Azure CLI login and `Microsoft.CognitiveServices/accounts/listKeys/action` permission. The helper uses the `azd` subscription, does not display the key, and leaves an existing environment key unchanged if retrieval fails. Turn off shell tracing (`set +x`) before sourcing it. The key is inherited by programs started from this shell, not stored in `azd`; unset it with `unset AZURE_OPENAI_API_KEY` when finished. Repeat in each new shell or after rotating the key. An `azd` hook cannot set the parent shell's environment.

Once `AZURE_OPENAI_API_KEY` is exported, save the non-secret endpoint and deployment names, then start FreeHand in a trusted, disposable directory without pasting the key into a command:

```bash
AZURE_OPENAI_ENDPOINT="$(azd env get-value AZURE_OPENAI_ENDPOINT)"
AZURE_OPENAI_DEPLOYMENT="$(azd env get-value AZURE_OPENAI_DEPLOYMENT)"
mkdir -p ~/freehand-foundry-test
cd ~/freehand-foundry-test
freehand --provider openai-responses \
  --api-base "$AZURE_OPENAI_ENDPOINT" \
  --api-key-env AZURE_OPENAI_API_KEY \
  --model "$AZURE_OPENAI_DEPLOYMENT"
```

That opens an interactive session. For a quick smoke test, add `-p 'Reply with exactly: Foundry connection works.'` to the command. The environment variable needs to be available each time you launch FreeHand. A nonempty environment key takes precedence over a saved key; if it’s unset, FreeHand falls back to its saved key, if any.

To enter a key into the current bash or zsh shell without echoing it or putting it in shell history:

```bash
printf 'Azure OpenAI key: '
read -rs AZURE_OPENAI_API_KEY
echo
export AZURE_OPENAI_API_KEY
```

For future terminal sessions, use a trusted secret manager or private environment setup. Don’t put the key in command arguments, committed files, or shared shell startup files.

### PowerShell key helper

From the repository directory, run the PowerShell helper in the current PowerShell session:

```powershell
.\scripts\set-azure-openai-key.ps1
```

It retrieves the key using the selected `azd` subscription and sets `$env:AZURE_OPENAI_API_KEY` in that PowerShell process. It has the same Azure CLI login and list-keys permission requirements as the bash helper, leaves an existing key unchanged on failure, and does not store it in `azd`. Disable PowerShell tracing and avoid recording the session. Child processes inherit the key; remove it with `Remove-Item Env:AZURE_OPENAI_API_KEY` when finished. Repeat in each new PowerShell session or after key rotation.

Windows PowerShell and WSL have separate environments: the key is not automatically transferred to WSL. For FreeHand on Windows, use WSL2 and source the bash helper **inside WSL**, as in Option A. If your PowerShell execution policy blocks local scripts, follow your organization's policy; see Microsoft's [execution policy guidance](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_execution_policies).

### Option B: Save the key and make Azure the default

To use Azure by default in new sessions, run:

```bash
freehand login azure --default \
  --resource "$(azd env get-value AZURE_FOUNDRY_NAME)" \
  --deployment "$(azd env get-value AZURE_OPENAI_DEPLOYMENT)"
```

FreeHand asks for a key even if `AZURE_OPENAI_API_KEY` is set. Paste it at the hidden prompt; FreeHand saves it in its private `~/.freehand/auth.json`. A nonempty environment key still takes precedence when a session starts. If you’ve already logged in and configured the intended deployment, you can skip logging in again.

With the default deployment name, the equivalent explicit command is:

```bash
freehand login azure --default \
  --resource "$(azd env get-value AZURE_FOUNDRY_NAME)" \
  --deployment gpt-6.1-terra
```

Use the `azure` preset, not `azure-claude`. FreeHand sends the Azure **deployment name**; the underlying model and version are configured in the infrastructure, not as a separate FreeHand model-version setting. Log in again after changing deployments, or use the explicit session flags in Option A. Start a new session after changing configuration; existing sessions can hang on to their old settings.

The Azure endpoint uses the Responses API. See [FreeHand security](https://github.com/microsoft/FreeHand/blob/main/docs/security.md). Never commit or share the key, put it in `azd` outputs, or paste it into a chat. If a key leaks, rotate it in the portal and log in again. Protect terminal scrollback and recordings after viewing a key.

## 4. Try a smoke test 🧪

If you chose Option B, start a new session from a trusted, disposable working directory:

```bash
mkdir -p ~/freehand-foundry-test
cd ~/freehand-foundry-test
freehand -p 'Reply with exactly: Foundry connection works.'
```

A successful response confirms the connection. For an interactive session, run `freehand` instead. FreeHand may not obey an exact-output prompt every time, even when the connection is working—models can be a little too creative for their own good.

Here’s an example of a successful connection:

![FreeHand successfully connected to Microsoft Foundry](../assets/foundry.jpeg)

> **Safety note:** FreeHand has no sandbox or command approval. Model-generated commands run with your user's permissions and may access files and credentials. Use an isolated container or VM for untrusted work, and read FreeHand's [security model](https://github.com/microsoft/FreeHand/blob/main/docs/security.md).

## Optional: Try Claude on Foundry

The template deploys an OpenAI model, **not Claude**. To use FreeHand's Anthropic Messages preset, first deploy an available Claude model in the same Foundry project through the portal. Claude requires Marketplace eligibility, permissions, acceptance of terms, and a supported subscription, region, and model. See [Deploy and use Claude models in Microsoft Foundry](https://learn.microsoft.com/azure/foundry/foundry-models/how-to/use-foundry-models-claude). Note the **deployment name** and any charges.

Then, from the repository directory, run:

```bash
freehand login azure-claude --default \
  --resource "$(azd env get-value AZURE_FOUNDRY_NAME)" \
  --deployment '<your-claude-deployment-name>'
```

Paste the Foundry resource key at the prompt. This preset uses `https://<resource>.services.ai.azure.com/anthropic` and the Anthropic Messages API. Start a new FreeHand session and run the smoke test above. This optional deployment is created outside the template, but `azd down` removes it along with the resource group.

## Troubleshooting

- **Provisioning fails:** Check model, version, region, and SKU availability; quota; Azure policy; resource-provider registration; and permissions. Pick a supported combination using the README settings and retry `azd provision`.
- **401/403:** Check the resource key, selected subscription, local authentication policy, and public network access. Retrieving keys requires list-keys permission; permission to deploy a model alone may not be enough. Copy the key from the Foundry resource, not a project or another resource.
- **404 or model not found:** Use the resource **name** and exact successful deployment **name**—not the model version, project name, or endpoint URL. Use `azure` for an Azure OpenAI Responses-compatible deployment and `azure-claude` for a Claude deployment.
- **429 or quota errors:** Check deployment quota and rate limits in Azure. Increase capacity as described in the [README](../README.md#increase-model-throughput), reduce usage, select a region with quota, or request an increase. Honor retry delays and back off on 429s. Capacity is not a spending limit.
- **FreeHand keeps using the old provider:** Run the appropriate `freehand login ... --default` command and start a new session instead of continuing an old one.
