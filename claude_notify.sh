#!/bin/bash
# Claude CodeのNotificationフックの内容を、Windowsのトースト通知で表示する
set -euo pipefail

input=$(cat)
message=$(jq -r '.message // ""' <<<"$input")
title=$(jq -r '.title // "Claude Code"' <<<"$input")

~/dotfiles/wsl_notify.sh "$message" "$title" Claude
