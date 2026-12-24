#!/bin/bash
# dunstが受け取った通知を、Windowsのトースト通知で表示する (.config/dunst/dunstrc から呼ばれる)
set -euo pipefail

# 本文はマークアップとして送られてくるので、タグを外して、エスケープを元に戻す
body=$(sed -E \
    -e 's#</?(b|i|u|a|img)([[:space:]][^>]*)?/?>##g' \
    -e 's/&lt;/</g; s/&gt;/>/g; s/&quot;/"/g' \
    -e "s/&(apos|#39);/'/g" \
    -e 's/&amp;/\&/g' <<<"${DUNST_BODY:-}")

~/dotfiles/wsl_notify.sh "$body" "${DUNST_SUMMARY:-}" "${DUNST_APP_NAME:-}"
