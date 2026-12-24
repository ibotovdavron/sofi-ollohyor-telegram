#!/usr/bin/env bash
# Baza qoidalarini vaqtinchalik mahalliy Postgres'da sinaydi. Haqiqiy Supabase bazasiga ulanmaydi.
set -euo pipefail
cd "$(dirname "$0")/.."
bin=$(ls -d /usr/lib/postgresql/*/bin | sort -V | tail -1)
dir=$(mktemp -d); as=(); [ "$(id -u)" = 0 ] && { chown postgres "$dir"; as=(runuser -u postgres --); }
trap '"${as[@]}" "$bin/pg_ctl" -D "$dir/d" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$dir"' EXIT
"${as[@]}" "$bin/initdb" -D "$dir/d" -U postgres -A trust >/dev/null
"${as[@]}" "$bin/pg_ctl" -D "$dir/d" -w -o "-k $dir -c listen_addresses=''" -l "$dir/log" start >/dev/null
q=("$bin/psql" -h "$dir" -U postgres -v ON_ERROR_STOP=1 -qX)
"${q[@]}" -f tests/supabase_stub.sql
"${q[@]}" -f vaxshivor/schema.sql
if [ -z "${NO_MIGRATION:-}" ]; then for m in supabase/migrations/*.sql; do "${q[@]}" -f "$m"; "${q[@]}" -f "$m"; done; fi
out=$("${q[@]}" -At -F ' | ' -f tests/db_rules.sql | grep -E '^[0-9]+ \|')
echo "$out"
if echo "$out" | grep -q ' | f | '; then echo "XATO: ba'zi qoidalar ishlamadi"; exit 1; fi
echo "Baza qoidalari: $(echo "$out" | wc -l) ta tekshiruv o'tdi"
