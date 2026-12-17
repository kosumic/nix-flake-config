# Only the Installed Build layers of ghcr.io/epicgames/unreal-engine:dev-5.9.0,
# including templates and excluding optional debug symbols.
umask 077
cache="${XDG_CACHE_HOME:-$HOME/.cache}/unreal-5.9.0"
mkdir -p "$cache" "$(dirname "$root")"
cd "$cache"
exec 9>install.lock
flock -n 9 || { echo "Unreal installation already in progress." >&2; exit 1; }
if [[ -x "$root/Engine/Binaries/Linux/UnrealEditor" ]]; then
  echo "Already installed at $root"
  exit 0
fi
if [[ -e "$root" ]]; then
  echo "Refusing to overwrite an existing directory at $root" >&2
  exit 1
fi

# Keep GitHub credentials and short-lived download URLs out of argv and the store.
download_list() {
  local user token digest file url
  user=$(gh api user --jq .login)
  token=$(printf 'user = "%s:%s"\n' "$user" "$(gh auth token)" |
    curl -fsS -K - 'https://ghcr.io/token?service=ghcr.io&scope=repository:epicgames/unreal-engine:pull' |
    jq -er .token)
  while read -r digest file; do
    url=$(printf 'header = "Authorization: Bearer %s"\n' "$token" |
      curl -fsS -K - -o /dev/null -w '%{redirect_url}' "https://ghcr.io/v2/epicgames/unreal-engine/blobs/sha256:$digest")
    [[ $url == https://* ]] || { echo "Missing download URL for $file" >&2; exit 1; }
    printf '%s\n  out=%s\n  checksum=sha-256=%s\n' "$url" "$file" "$digest"
  done < "$layers"
}

if ! sha256sum --check --status "$layers" 2>/dev/null; then
  echo "Downloading Unreal Engine components to $cache"
  download_list | aria2c --no-conf --input-file=- --quiet --continue=true \
    --auto-file-renaming=false --file-allocation=none --check-integrity=true \
    --max-concurrent-downloads=4 --split=8 --max-connection-per-server=8 \
    --max-tries=5 --retry-wait=5
  sha256sum --check "$layers"
fi

# Publish only a complete tree. Interrupted extractions can be resumed.
mkdir -p "$root.partial"
while read -r _ file; do
  echo "Extracting $file"
  tar -xzf "$file" -C "$root.partial" --no-same-owner --strip-components=3 home/ue4/UnrealEngine
done < "$layers"
test -x "$root.partial/Engine/Binaries/Linux/UnrealEditor"
mv -T "$root.partial" "$root"
echo "Installed Unreal Engine at $root"
