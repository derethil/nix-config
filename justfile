# Shared print/eval helpers available unprefixed to every recipe below
import 'just/shared.just'

# Everyday flake/lint recipes, available unprefixed
import 'just/flake.just'
import 'just/lint.just'
import 'just/renovate.just'

# Secrets management recipes
mod secrets 'just/secrets.just'

# Restic backup management and restoration
mod backup 'just/backup.just'

# Host provisioning and homelab host access
mod host 'just/host.just'

# macOS (darwin) maintenance recipes
mod mac 'just/mac.just'

[private]
default:
    @just --list
