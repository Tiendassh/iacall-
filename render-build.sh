#!/usr/bin/env bash
set -euo pipefail
: "${SUPABASE_URL:?Set SUPABASE_URL in Render environment}"
: "${SUPABASE_PUBLISHABLE_KEY:?Set SUPABASE_PUBLISHABLE_KEY in Render environment}"
rm -rf dist
mkdir -p dist
cp frontend/real.html dist/index.html
cp frontend/circulo.css frontend/circulo.js dist/
cat > dist/config.js <<EOF
window.CIRCULO_CONFIG = {
  url: "${SUPABASE_URL}",
  publishableKey: "${SUPABASE_PUBLISHABLE_KEY}"
};
EOF
