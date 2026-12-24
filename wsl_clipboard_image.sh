#!/bin/bash
# Windowsでコピーした画像を、X11のアプリ (Claude DesktopやChrome) に貼り付けられるようにする
# WSLgはX11のアプリにテキストしか渡さないので、画像の時だけWindowsから取り出して、PNGで置き直す
# (wsl-clipboard-image.service から起動する。clipnotifyとxclipが必要)
set -uo pipefail

# WSLgがWindowsのクリップボードをX11に出している時の形式 (中身が画像でも、いつもこの4つ)
readonly WSLG_TARGETS=$'TIMESTAMP\nTARGETS\nUTF8_STRING\nTEXT'

# テキスト (UTF8_STRING) は読まないこと。Windowsでのコピーの直後に読むと、WSLgのweston 9.0.0が
# assertで落ちて、WSLgのアプリが全部閉じることがある (libweston/backend-rdp/rdpclip.c)
x11_read() {
    timeout 5 xclip -selection clipboard -t "$1" -o 2>/dev/null
}

# Windowsのクリップボードの画像をPNGで出力する。画像がない時や、テキストもある時 (Excelなど) は何も出さない
windows_image() {
    /mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -NonInteractive -STA -Command '
        Add-Type -AssemblyName System.Windows.Forms, System.Drawing
        $clipboard = [Windows.Forms.Clipboard]
        if ($clipboard::ContainsText()) { exit }
        $png = $clipboard::GetData("PNG")
        if ($png -isnot [IO.MemoryStream]) {
            $image = $clipboard::GetImage()
            if (-not $image) { exit }
            $png = New-Object IO.MemoryStream
            $image.Save($png, [Drawing.Imaging.ImageFormat]::Png)
        }
        $stdout = [Console]::OpenStandardOutput()
        $png.WriteTo($stdout)
        $stdout.Flush()
    ' </dev/null
}

png=$(mktemp -p "${XDG_RUNTIME_DIR:-/tmp}" wsl-clipboard-image.XXXXXX) || exit 1
trap 'rm -f "$png"' EXIT

last_state=
while :; do
    # 調べている間のコピーを取りこぼさないように、先に見張りを始める
    clipnotify &
    watcher=$!

    targets=$(x11_read TARGETS)
    # clipnotifyはマウスでの選択にも反応するので、時刻も見て、新しいコピーの時だけ調べる
    # Linuxのアプリ (このスクリプトも含む) が置いたものは、上書きしない
    case "$targets" in
        "$WSLG_TARGETS") state="wslg $(x11_read TIMESTAMP)" ;;
        "") state=empty ;;
        *) state=linux ;;
    esac

    if [[ "$state" != linux && "$state" != "$last_state" ]]; then
        windows_image >"$png"
        if [[ ! -s "$png" ]]; then
            last_state=$state
        elif kill -0 "$watcher" 2>/dev/null; then
            last_state=$state
            xclip -selection clipboard -t image/png -i "$png"
        else
            # 取り出している間に別のものがコピーされたかもしれないので、置かずに調べ直す
            last_state=
        fi
        : >"$png"
    fi

    # Xサーバーにつながらない時は終了して、systemdに起動し直してもらう
    wait "$watcher" || exit 1
    # WSLgは1回のコピーで2回通知するので、落ち着いてから調べる
    sleep 0.1
done
