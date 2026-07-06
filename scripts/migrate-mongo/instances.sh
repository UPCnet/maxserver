# shellcheck shell=bash
# 12 tenants PRO — specs/migrate_mongo/spec.md §3, specs/PROJECT.md §6.1
MAX_MIGRATE_INSTANCES=(
  demoupcnet
  unite
  medichem
  nanomol
  abacus
  generali
  provital
  blanquerna
  aspb
  enginyersbcn
  evca
  apdcat
)

# PRE subset (PROJECT.md §6.3) — per dry-run escalat
MAX_MIGRATE_PRE_INSTANCES=(
  abacus
  enginyersbcn
  miranza
  provital
  xaradpd
  unite
)

max_migrate_dbs_for_instance() {
  local instance="$1"
  printf 'max_%s\n' "$instance"
  printf 'osiris_%s\n' "$instance"
}

max_migrate_all_dbs() {
  local instance
  for instance in "${MAX_MIGRATE_INSTANCES[@]}"; do
    max_migrate_dbs_for_instance "$instance"
  done
}
