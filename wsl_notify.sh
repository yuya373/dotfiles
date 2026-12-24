#!/bin/bash
# Windowsのトースト通知を出す
# usage: wsl_notify.sh <本文> [タイトル] [アプリ名]

# 「-」で始まる文字もそのまま渡せるように、「-名前:値」の形にする
# (値が空だと次の引数を値として取り込んでしまうので、本文は空白にして、ほかは渡さない)
args=("-Prompt:${1:- }")
[[ -n "${2:-}" ]] && args+=("-Title:$2")
[[ -n "${3:-}" ]] && args+=("-AppName:$3")

# systemdから呼ばれた時はPATHに/mnt/cがないので、絶対パスで指定する
/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe \
    -Sta -NoProfile -WindowStyle Hidden -ExecutionPolicy RemoteSigned \
    -File c:/Users/yuya373/notify.ps1 "${args[@]}" </dev/null
