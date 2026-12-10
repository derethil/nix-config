set working-directory := ".."

# Homelab host access (rootless podman user)
import 'host/homelab.just'

[private]
default:
    @just --list host

[private]
wait-for-host hostname ip:
    #!/usr/bin/env bash
    set -euo pipefail
    user=$(just eval {{ hostname }} config.internal.primaryUser)

    just print "{{ YELLOW }}" "==> Cleaning stale SSH host key entries for {{ ip }}..."
    ssh-keygen -R "{{ ip }}" >/dev/null 2>&1 || true
    ssh-keygen -R "{{ hostname }}" >/dev/null 2>&1 || true

    just print "{{ GREEN }}" "==> Waiting for {{ hostname }} ({{ ip }}) to accept SSH connections..."
    until ssh \
        -o ConnectTimeout=5 \
        -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile=/dev/null \
        "$user@{{ ip }}" "true" 2>/dev/null; do
        sleep 5
        just print "{{ YELLOW }}" "    still waiting for {{ ip }}..."
    done
    just print "{{ GREEN }}" "==> Connection established!"

[private]
sync hostname ip:
    #!/usr/bin/env bash
    set -euo pipefail
    just submodule-update
    user=$(just eval {{ hostname }} config.internal.primaryUser)
    root=$(just eval {{ hostname }} config.internal.flakeRoot)
    just print "{{ GREEN }}" "==> Syncing flake to $root on {{ hostname }}..."
    ssh "$user@{{ ip }}" "mkdir -p $root"
    rsync -av --exclude='.git' ./ "$user@{{ ip }}:$root"

[private]
switch hostname ip:
    #!/usr/bin/env bash
    set -euo pipefail
    user=$(just eval {{ hostname }} config.internal.primaryUser)
    root=$(just eval {{ hostname }} config.internal.flakeRoot)
    just print "{{ GREEN }}" "==> Switching {{ hostname }} to its configuration..."
    ssh -t "$user@{{ ip }}" "sudo nixos-rebuild switch --flake '$root#{{ hostname }}'"

[private]
install hostname ip target_user="root" build_on="local":
    #!/usr/bin/env bash
    set -euo pipefail

    # ─── DEPS CHECK & AUTO-SHELL ─────────────────────────────────────────────

    if ! (command -v ssh-to-age &>/dev/null && command -v nixos-anywhere &>/dev/null); then
        just print "{{ YELLOW }}" "==> Required tools missing. Re-running inside a nix shell..."
        exec nix shell nixpkgs#ssh-to-age nixpkgs#nixos-anywhere nixpkgs#sops nixpkgs#age \
            --command bash -c 'just host install "$1" "$2" "$3" "$4"' -- "{{ hostname }}" "{{ ip }}" "{{ target_user }}" "{{ build_on }}"
        exit 0
    fi

    # ─── SETUP ───────────────────────────────────────────────────────────────

    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT

    just submodule-update
    git add "hosts/{{ hostname }}"

    # ─── LUKS ENCRYPTION ─────────────────────────────────────────────────────

    luks_device=$(just eval {{ hostname }} config.internal.boot.impermanence.luksDevice)
    sops_file=$(just secrets get-path)
    if [[ -n "$luks_device" ]]; then
        just print "{{ GREEN }}" "==> LUKS device '$luks_device' configured — extracting password..."
        sops -d --extract "[\"machine\"][\"{{ hostname }}\"][\"luksPassword\"]" "$sops_file" > "$tmp/luks-password.txt" \
            || { just print "{{ RED }}" "No machine.{{ hostname }}.luksPassword found in secrets.yaml" >&2; exit 1; }
        chmod 600 "$tmp/luks-password.txt"
        disk_encryption_flag=(--disk-encryption-keys /tmp/secret.key "$tmp/luks-password.txt")
    else
        just print "{{ YELLOW }}" "==> No LUKS device configured for {{ hostname }} — skipping disk encryption"
        disk_encryption_flag=()
    fi

    # ─── SSH HOST KEYS & SOPS RECIPIENT ──────────────────────────────────────

    just print "{{ GREEN }}" "==> Generating SSH host keys for {{ hostname }}..."
    ssh-keygen -t ed25519 -f "$tmp/ssh_host_ed25519_key" -N "" -C "root@{{ hostname }}"
    ssh-keygen -t rsa -b 4096 -f "$tmp/ssh_host_rsa_key" -N "" -C "root@{{ hostname }}"

    ssh-to-age -private-key -i "$tmp/ssh_host_ed25519_key" -o "$tmp/age_key.txt"
    age_key=$(age-keygen -y "$tmp/age_key.txt")
    echo "    age key: $age_key"

    just print "{{ GREEN }}" "==> Registering {{ hostname }} as a sops recipient..."
    just host _write-sops-key {{ hostname }} "$age_key"
    just secrets rekey
    just secrets commit -p

    just print "{{ GREEN }}" "==> Pushing config repo so the updated submodule pointer is available remotely..."
    git push

    # ─── HARDWARE.NIX GENERATION ─────────────────────────────────────────────

    hw_file="hosts/{{ hostname }}/_hardware.nix"
    hw_flag=()
    if [[ ! -f "$hw_file" ]]; then
        just print "{{ YELLOW }}" "==> No $hw_file found — will generate from target hardware"
        hw_flag=(--generate-hardware-config nixos-generate-config "$hw_file")
    fi

    # ─── PATH RESOLUTION FOR IMPERMANENCE ────────────────────────────────────

    impermanence_enabled=$(just eval {{ hostname }} config.internal.boot.impermanence.enabled)
    if [[ "$impermanence_enabled" == "true" ]]; then
        just print "{{ GREEN }}" "==> Impermanence detected. Writing keys to persistent volume path..."
        persist_prefix="/persist"
    else
        just print "{{ YELLOW }}" "==> Impermanence disabled. Writing keys to standard path..."
        persist_prefix=""
    fi

    # ─── EXTRA FILES ─────────────────────────────────────────────────────────

    just print "{{ GREEN }}" "==> Preparing extra-files..."
    install -d -m 755 "$tmp/extra-files${persist_prefix}/etc/ssh"
    install -m 600 "$tmp/ssh_host_ed25519_key" "$tmp/extra-files${persist_prefix}/etc/ssh/ssh_host_ed25519_key"
    install -m 644 "$tmp/ssh_host_ed25519_key.pub" "$tmp/extra-files${persist_prefix}/etc/ssh/ssh_host_ed25519_key.pub"
    install -m 600 "$tmp/ssh_host_rsa_key" "$tmp/extra-files${persist_prefix}/etc/ssh/ssh_host_rsa_key"
    install -m 644 "$tmp/ssh_host_rsa_key.pub" "$tmp/extra-files${persist_prefix}/etc/ssh/ssh_host_rsa_key.pub"

    install -d -m 755 "$tmp/extra-files${persist_prefix}/etc/sops/age"
    install -m 600 "$tmp/age_key.txt" "$tmp/extra-files${persist_prefix}/etc/sops/age/keys.txt"

    # ─── CONFIRMATION & INSTALL ───────────────────────────────────────────────

    just print "{{ RED }}" "This will WIPE the disk on {{ hostname }} ({{ ip }}). Continue? [y/N]"
    read -r confirm
    [[ "$confirm" =~ ^[Yy]$ ]] || { just print "{{ YELLOW }}" "Cancelled."; exit 1; }

    nixos-anywhere \
        --flake '.#{{ hostname }}' \
        --target-host {{ target_user }}@{{ ip }} \
        "${disk_encryption_flag[@]}" \
        "${hw_flag[@]}" \
        --extra-files "$tmp/extra-files" \
        --build-on {{ build_on }}

    if [[ ${#hw_flag[@]} -gt 0 ]]; then
        just print "{{ GREEN }}" "==> Committing generated hardware config..."
        git add "$hw_file"
        git commit -m "feat(hosts): add hardware config for {{ hostname }}"
        just print "{{ YELLOW }}" "==> Warning: hardware config committed locally but not pushed to Git."
    fi

# Bootstrap a new host by installing NixOS, waiting for it to come online, and deploying the flake
[arg("build_on", long="build-on", short="b", pattern="^(local|remote)$", help="'local' builds on this machine, 'remote' builds on the target")]
[arg("ip", pattern="^([0-9]{1,3}[.]){3}[0-9]{1,3}$", help="IP address of the target machine")]
[arg("hostname", help="NixOS configuration name (must match a flake output)")]
[arg("target_user", long="target-user", short="u", help="SSH user on the installer ISO (default: root)")]
bootstrap hostname ip target_user="root" build_on="local":
    just host install {{ hostname }} {{ ip }} {{ target_user }} {{ build_on }}
    just host wait-for-host {{ hostname }} {{ ip }}

    just host identity $(just eval {{ hostname }} config.internal.primaryUser) {{ ip }}

    just host sync {{ hostname }} {{ ip }}
    just host switch {{ hostname }} {{ ip }}

# Register an already-running host by fetching its existing SSH key
[arg("ip", pattern="^([0-9]{1,3}[.]){3}[0-9]{1,3}$", help="IP address of the running host")]
[arg("hostname", help="NixOS configuration name (must match a flake output)")]
add hostname ip:
    #!/usr/bin/env bash
    set -euo pipefail
    age_key=$(ssh root@{{ ip }} "cat /etc/ssh/ssh_host_ed25519_key.pub" | nix run nixpkgs#ssh-to-age)
    just host _write-sops-key {{ hostname }} "$age_key"
    just secrets rekey
    just secrets commit

# Copy personal age identity onto a machine so home-manager can decrypt secrets
[arg("ip", pattern="^([0-9]{1,3}[.]){3}[0-9]{1,3}$", help="IP address of the target machine")]
[arg("user", help="SSH user on the target machine")]
identity user ip:
    #!/usr/bin/env bash
    set -euo pipefail
    key="${SOPS_AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}"

    if [[ ! -f "$key" ]]; then
        just print "{{ RED }}" "==> Error: No personal age key found at $key" >&2
        exit 1
    fi

    ctl=$(mktemp -u)
    trap 'ssh -o ControlPath="$ctl" -O exit {{ user }}@{{ ip }} 2>/dev/null || true' EXIT
    opts=(-o ControlMaster=auto -o ControlPath="$ctl" -o ControlPersist=60 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null)

    just print "{{ GREEN }}" "==> Provisioning age identity to {{ user }}@{{ ip }}..."
    ssh "${opts[@]}" {{ user }}@{{ ip }} 'install -d -m 700 "$HOME/.config/sops" "$HOME/.config/sops/age"'
    scp "${opts[@]}" "$key" {{ user }}@{{ ip }}:.config/sops/age/keys.txt
    ssh "${opts[@]}" {{ user }}@{{ ip }} 'chmod 600 "$HOME/.config/sops/age/keys.txt"'
    just print "{{ GREEN }}" "==> Successfully provisioned age identity."

# internal: print the age key to add, wait for manual edit
[private]
_write-sops-key hostname age_key:
    @just print "{{ YELLOW }}" "Add under 'keys:' in .sops.yaml:"
    @echo "  - &{{ hostname }} {{ age_key }}"
    @just print "{{ YELLOW }}" "And '*{{ hostname }}' to the relevant key_groups."
    @read -p "$(printf '\033[1;32mPress enter once .sops.yaml is updated...\033[0m')" _
