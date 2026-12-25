#!/usr/bin/env bash
# Construeix el lloc estàtic a dist/ i injecta la configuració de Supabase.
# Serveix per a Cloudflare Pages (build command: bash scripts/build.sh, output: dist)
# i és equivalent al pas de build dels workflows de GitHub Pages.
#
# Variables necessàries: SUPABASE_URL, SUPABASE_KEY
set -euo pipefail

# Diagnòstic: només noms i longituds, mai els valors
echo "== Variables de Supabase disponibles en aquest build:"
env | cut -d= -f1 | grep -i supabase || echo "   (cap variable que contingui SUPABASE)"
for v in SUPABASE_URL SUPABASE_KEY; do
  if [ -n "${!v:-}" ]; then
    echo "   $v: definida, longitud del valor = $(printf '%s' "${!v}" | wc -c)"
  else
    echo "   $v: NO definida o buida"
  fi
done

: "${SUPABASE_URL:?Cal definir SUPABASE_URL}"
: "${SUPABASE_KEY:?Cal definir SUPABASE_KEY}"

cd "$(dirname "$0")/.."

rm -rf dist
mkdir dist

# Copiar el lloc, excloent repositori, workflows, documentació i SQL
tar --exclude='./.git' --exclude='./.github' --exclude='./dist' --exclude='./scripts' \
    --exclude='*.md' --exclude='*.sql' --exclude='__pycache__' \
    -cf - . | tar -xf - -C dist

# Injectar la configuració als scripts que la necessiten
for f in dist/script.js dist/admin.js dist/calendar.js dist/stats.js; do
  [ -f "$f" ] || continue
  sed -i "s#__SUPABASE_URL__#${SUPABASE_URL}#g" "$f"
  sed -i "s#__SUPABASE_KEY__#${SUPABASE_KEY}#g" "$f"
  if grep -q "__SUPABASE_" "$f"; then
    echo "ERROR: queda un placeholder a $f" >&2
    exit 1
  fi
done

# Còpia de prova a /dev/ (com fan els workflows actuals)
mkdir -p dist/dev
tar --exclude='./dev' -cf - -C dist . | tar -xf - -C dist/dev

echo "Build correcte: $(find dist -type f | wc -l) fitxers a dist/"
