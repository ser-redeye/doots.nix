# SOPS_AGE_KEY_FILE comes from the NixOS configuration.

usage() {
  cat >&2 <<'USAGE'
Usage: hestia-secrets <command>

  edit <file>         open an encrypted file in a plain editor, or create it
  updatekeys          apply the keys in .sops.yaml to every file
  check [--no-key] [<dir>]
                      check that sops encrypted every file, to the right keys,
                      here or in <dir>; --no-key leaves out decrypting them.

Run it from secrets location. <file> is relative to that,
e.g. services/actual/secrets.yaml.
USAGE
  exit 2
}

as_root() {
  sudo env "PATH=$PATH" "SOPS_AGE_KEY_FILE=$SOPS_AGE_KEY_FILE" "$@"
}

# sops with key, for writing files.
# Its temporary files go on a ramfs that only this process sees:
# Never swapped to disk, and gone when it exits
root_sops() {
  # shellcheck disable=SC2016 # expanded by the inner shell
  as_root TMPDIR=/tmp \
    "SOPS_EDITOR=nvim --clean -n --cmd 'set nobackup nowritebackup noundofile'" \
    unshare --mount bash -c 'mount -t ramfs -o mode=0700 ramfs /tmp && exec sops "$@"' sops "$@"
}

is_sopsdir() {
  if [ ! -e .sops.yaml ]; then
    echo "No .sops.yaml in $PWD. Run this from the top of the secrets location." >&2
    exit 1
  fi
}

# Collects everything that has to be encrypted.
list_files() {
  mapfile -d '' files < <(
    find . \( -path ./.git -o -path ./.githooks \) -prune -o ! -type d \
    ! -path ./.sops.yaml ! -path ./.gitignore ! -path ./README.md -print0
  )
  wait "$!"
  if [ ${#files[@]} -eq 0 ]; then exit 0; fi
}

edit() {
  mkdir -p "$(dirname "$1")"
  root_sops edit "$1"
  # Root creates a new file, but it typically belongs to the user.
  sudo chown --reference=.sops.yaml "$1"
}

# Two steps, both left to sops:
#   - `updatekeys` finds files that sops didn't encrypt, or whose keys don't
#     match .sops.yaml. It needs no private key for that.
#   - `decrypt` finds a readable value inside an encrypted file. The system
#     build has no key, so it skips this step with --no-key.
#
# NOTE: Using `updatekeys` as a check relies on a side effect, not a documented
# feature (as of sops 3.13.3). It compares the keys first and succeeds if they
# match. If they don't, it asks before changing the file, and fails because
# nobody can answer. Check this again if sops changes how it asks.
check() {
  local with_key=yes failed=0 file
  if [ "${1:-}" = --no-key ]; then
    with_key=no
    shift
  fi
  cd "${1:-.}"
  is_sopsdir
  list_files

  sops updatekeys "${files[@]}" </dev/null
  if [ "$with_key" = no ]; then exit 0; fi

  sudo -v
  for file in "${files[@]}"; do
    # sops's own message can quote the readable value, so it isn't shown.
    if ! as_root sops decrypt "$file" </dev/null >/dev/null 2>&1; then
      echo "$file: can't be decrypted. Was a value added or changed by hand?" >&2
      failed=1
    fi
  done
  exit "$failed"
}

[ $# -gt 0 ] || usage
command=$1
shift

case $command:$# in
  edit:1)
    is_sopsdir
    edit "$1"
    ;;
  updatekeys:0)
    is_sopsdir
    list_files
    root_sops updatekeys --yes "${files[@]}"
    ;;
  check:*) check "$@" ;;
  *) usage ;;
esac
