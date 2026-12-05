#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="$ROOT/build/KuroCat Todo.app"
APPS="$HOME/Applications"
DEST="$APPS/KuroCat Todo.app"

fail() {
  printf '%s\n' "$1" >&2
  /usr/bin/osascript - "$1" <<'APPLESCRIPT' || true
on run argv
  display dialog (item 1 of argv) buttons {"好"} with title "待办清单" with icon caution
end run
APPLESCRIPT
  exit 1
}

if ! /usr/bin/xcrun --find swiftc >/dev/null 2>&1 || ! /usr/bin/xcrun --show-sdk-path >/dev/null 2>&1; then
  /usr/bin/xcode-select --install 2>/dev/null || true
  fail "请先完成 Apple 命令行工具安装，然后再次双击本脚本。"
fi
/usr/bin/make -C "$ROOT" build || fail "构建失败，请查看终端中的错误信息。"

if [[ ! -d "$DEST/Contents" ]] || ! /usr/bin/diff -qr "$SOURCE/Contents" "$DEST/Contents" >/dev/null 2>&1; then
  mkdir -p "$APPS" || fail "无法创建用户应用程序文件夹。"
  WORK="$(mktemp -d "$APPS/.kurocat-todo.XXXXXX")" || fail "无法创建安装目录。"
  trap 'rm -rf "$WORK"' EXIT
  /usr/bin/ditto "$SOURCE" "$WORK/KuroCat Todo.app" || fail "无法复制待办清单应用。"
  "$ROOT/scripts/stop.command" || fail "请先从菜单栏退出待办清单，再重新运行安装脚本。"
  if [[ -e "$DEST" ]]; then
    mv "$DEST" "$WORK/previous.app" || fail "无法替换旧版本。"
  fi
  if ! mv "$WORK/KuroCat Todo.app" "$DEST"; then
    if [[ -e "$WORK/previous.app" ]] && ! mv "$WORK/previous.app" "$DEST"; then
      trap - EXIT
      fail "安装未完成，旧版本保留在：$WORK/previous.app"
    fi
    fail "无法安装到用户应用程序文件夹。"
  fi
fi
/usr/bin/open "$DEST" || fail "应用已安装，但无法打开：$DEST"
