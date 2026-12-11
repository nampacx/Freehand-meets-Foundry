# Source this file from the repository root in bash or zsh; do not execute it.
# azd outputs identify the resource, while the key stays in the current shell.
_freehand_set_azure_openai_key() {
  local subscription resource_group resource_name key

  if ! subscription="$(azd env get-value AZURE_SUBSCRIPTION_ID)" || [ -z "$subscription" ] ||
     ! resource_group="$(azd env get-value AZURE_RESOURCE_GROUP)" || [ -z "$resource_group" ] ||
     ! resource_name="$(azd env get-value AZURE_FOUNDRY_NAME)" || [ -z "$resource_name" ]; then
    echo 'Could not read the subscription and resource outputs from the selected azd environment.' >&2
    return 1
  fi

  if ! key="$(az cognitiveservices account keys list \
    --subscription "$subscription" \
    --resource-group "$resource_group" \
    --name "$resource_name" \
    --query key1 -o tsv)" || [ -z "$key" ]; then
    echo 'Could not retrieve the Foundry resource key; the existing environment key was not changed.' >&2
    return 1
  fi

  export AZURE_OPENAI_API_KEY="$key"
}

if _freehand_set_azure_openai_key; then
  unset -f _freehand_set_azure_openai_key
else
  unset -f _freehand_set_azure_openai_key
  return 1
fi
