#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
helper="$PWD/scripts/set-azure-openai-key.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/azd" <<'MOCK'
#!/usr/bin/env bash
[ "$1" = env ] && [ "$2" = get-value ] || exit 2
case "$3" in
  AZURE_SUBSCRIPTION_ID) [ "${MOCK_FAILURE:-}" != subscription ] || exit 1; echo 'subscription-id' ;;
  AZURE_RESOURCE_GROUP) [ "${MOCK_FAILURE:-}" != group ] || exit 1; echo 'resource-group' ;;
  AZURE_FOUNDRY_NAME) [ "${MOCK_FAILURE:-}" != name ] || exit 1; echo 'foundry-name' ;;
  *) exit 2 ;;
esac
MOCK
cat > "$tmp/az" <<'MOCK'
#!/usr/bin/env bash
[ "$#" -eq 14 ] && [ "$1" = cognitiveservices ] && [ "$2" = account ] &&
[ "$3" = keys ] && [ "$4" = list ] && [ "$5" = --subscription ] &&
[ "$6" = subscription-id ] && [ "$7" = --resource-group ] && [ "$8" = resource-group ] &&
[ "$9" = --name ] && [ "${10}" = foundry-name ] && [ "${11}" = --query ] &&
[ "${12}" = key1 ] && [ "${13}" = -o ] && [ "${14}" = tsv ] || exit 2
case "${MOCK_FAILURE:-}" in
  az) exit 1 ;;
  empty) exit 0 ;;
esac
printf '%s\n' mock-secret
MOCK
chmod +x "$tmp/azd" "$tmp/az"
export PATH="$tmp:$PATH" HELPER="$helper"

for shell in bash zsh; do
  if ! command -v "$shell" >/dev/null; then
    echo "Skipping $shell: not installed"
    continue
  fi
  output=$(MOCK_FAILURE= "$shell" -c '
    export AZURE_OPENAI_API_KEY=old-key
    source "$HELPER" || exit 1
    [ "$AZURE_OPENAI_API_KEY" = mock-secret ] || exit 2
    sh -c '\''[ "$AZURE_OPENAI_API_KEY" = mock-secret ]'\'' || exit 3
    if typeset -f _freehand_set_azure_openai_key >/dev/null; then exit 4; fi
  ' 2>&1)
  [ -z "$output" ] || { echo "$shell helper unexpectedly produced output" >&2; exit 1; }
  for failure in subscription group name az empty; do
    MOCK_FAILURE="$failure" "$shell" -c '
      export AZURE_OPENAI_API_KEY=old-key
      if source "$HELPER" 2>/dev/null; then exit 1; fi
      [ "$AZURE_OPENAI_API_KEY" = old-key ] || exit 2
      if typeset -f _freehand_set_azure_openai_key >/dev/null; then exit 3; fi
    '
  done
  echo "$shell key helper: success and failure cases OK"
done

if command -v pwsh >/dev/null; then
  export PS_HELPER="$PWD/scripts/set-azure-openai-key.ps1"
  output=$(MOCK_FAILURE= pwsh -NoProfile -Command '
    $env:AZURE_OPENAI_API_KEY = "old-key"
    & $env:PS_HELPER
    if ($env:AZURE_OPENAI_API_KEY -ne "mock-secret") { exit 1 }
    if ([System.Environment]::GetEnvironmentVariable("AZURE_OPENAI_API_KEY", "Process") -ne "mock-secret") { exit 2 }
  ' 2>&1)
  [ -z "$output" ] || { echo "PowerShell helper unexpectedly produced output" >&2; exit 1; }
  for failure in subscription group name az empty; do
    MOCK_FAILURE="$failure" pwsh -NoProfile -Command '
      $env:AZURE_OPENAI_API_KEY = "old-key"
      try { & $env:PS_HELPER; exit 1 } catch { }
      if ($env:AZURE_OPENAI_API_KEY -ne "old-key") { exit 2 }
      exit 0
    ' >/dev/null 2>&1
  done
  echo 'PowerShell key helper with mock CLI executables: success and failure cases OK'
else
  echo 'Skipping PowerShell executable checks: pwsh not installed'
fi
