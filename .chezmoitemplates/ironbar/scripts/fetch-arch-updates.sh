#!/usr/bin/env bash

CACHE_FILE="/tmp/arch-updates-cache.json"
FLAG_FILE="/tmp/arch-updates-has-updates"
LOCK_FILE="/tmp/arch-updates-${UID}.lock"
FAIL_FILE="/tmp/arch-updates-${UID}.fail"
CACHE_TTL=600
MAX_STALE_TTL=3600
FAIL_COOLDOWN=60

FORCE=0
if [ "${1:-}" = "--force" ]; then
  FORCE=1
fi

file_age() {
  local path="$1"
  local mtime
  mtime=$(stat -c %Y "$path" 2>/dev/null) || return 1
  echo $(( $(date +%s) - mtime ))
}

write_cache_atomic() {
  local content="$1"
  local tmp_file
  tmp_file=$(mktemp "${CACHE_FILE}.XXXXXX") || return 1
  printf '%s\n' "$content" > "$tmp_file" && mv -f "$tmp_file" "$CACHE_FILE"
}

check_official_updates() {
  local out status

  if command -v checkupdates >/dev/null 2>&1; then
    out=$(checkupdates 2>/dev/null)
    status=$?
    if [ "$status" -eq 0 ]; then
      printf '%s\n' "$out"
      return 0
    elif [ "$status" -eq 2 ]; then
      return 2
    fi
    return 1
  fi

  # Fallback when pacman-contrib (checkupdates) is not installed
  if ! command -v fakeroot >/dev/null 2>&1 || ! command -v pacman >/dev/null 2>&1; then
    return 127
  fi

  local checkdb="${TMPDIR:-/tmp}/checkup-db-${UID}"
  mkdir -p "$checkdb/sync" || return 1
  ln -sfn /var/lib/pacman/local "$checkdb/local" || return 1
  rm -f "$checkdb/db.lck"
  cp -au /var/lib/pacman/sync/*.db "$checkdb/sync/" 2>/dev/null || true

  if ! fakeroot -- pacman -Sy --dbpath "$checkdb" --disable-sandbox --logfile /dev/null >/dev/null 2>&1; then
    return 1
  fi

  out=$(pacman -Qu --dbpath "$checkdb" 2>/dev/null | grep -v '\[ignored\]' || true)
  if [ -n "$out" ]; then
    printf '%s\n' "$out"
    return 0
  fi
  return 2
}

filter_updates() {
  awk 'NF >= 4 && $3 == "->" && $0 !~ /\[ignored\]/'
}

# Serialize concurrent invocations (bar poll + click refresh)
exec 9>"$LOCK_FILE"
flock 9

# Fast-path fresh cache unless forced
if [ "$FORCE" -eq 0 ] && [ -f "$CACHE_FILE" ]; then
  if age=$(file_age "$CACHE_FILE") && [ "$age" -lt "$CACHE_TTL" ]; then
    cat "$CACHE_FILE"
    exit 0
  fi
fi

# Avoid hammering mirrors on transient network failure during frequent polls
if [ "$FORCE" -eq 0 ] && [ -f "$FAIL_FILE" ]; then
  if fail_age=$(file_age "$FAIL_FILE") && [ "$fail_age" -lt "$FAIL_COOLDOWN" ]; then
    if [ -f "$CACHE_FILE" ] && age=$(file_age "$CACHE_FILE") && [ "$age" -lt "$MAX_STALE_TTL" ]; then
      cat "$CACHE_FILE"
      exit 0
    fi
    rm -f "$FLAG_FILE"
    exit 1
  fi
fi

# 檢查官方套件更新
OFFICIAL_RAW=$(check_official_updates)
CHECK_STATUS=$?

if [ "$CHECK_STATUS" -eq 0 ]; then
  OFFICIAL_UPDATES=$(printf '%s\n' "$OFFICIAL_RAW" | filter_updates)
  OFFICIAL_COUNT=$(printf '%s\n' "$OFFICIAL_UPDATES" | awk 'NF { c++ } END { print c + 0 }')
elif [ "$CHECK_STATUS" -eq 2 ]; then
  OFFICIAL_UPDATES=""
  OFFICIAL_COUNT=0
else
  # 發生錯誤（例如網路尚未連線、DNS 未就緒、mirror 逾時等）
  touch "$FAIL_FILE"
  # 僅在快取仍新鮮（1 小時內）時暫時沿用，避免永久顯示過期數字
  if [ -f "$CACHE_FILE" ] && age=$(file_age "$CACHE_FILE") && [ "$age" -lt "$MAX_STALE_TTL" ]; then
    cat "$CACHE_FILE"
    exit 0
  fi
  rm -f "$FLAG_FILE" "$CACHE_FILE"
  exit 1
fi

rm -f "$FAIL_FILE"

# 檢查 AUR 套件更新
AUR_UPDATES=""
AUR_COUNT=0
if command -v yay >/dev/null 2>&1; then
  AUR_RAW=$(yay -Qua 2>/dev/null || true)
  if [ -n "$AUR_RAW" ]; then
    AUR_UPDATES=$(printf '%s\n' "$AUR_RAW" | filter_updates)
    AUR_COUNT=$(printf '%s\n' "$AUR_UPDATES" | awk 'NF { c++ } END { print c + 0 }')
  fi
fi

TOTAL_COUNT=$((OFFICIAL_COUNT + AUR_COUNT))

# 沒有更新時返回空內容並刪除標記檔
if [ "$TOTAL_COUNT" -eq 0 ]; then
  rm -f "$FLAG_FILE"
  OUTPUT='{"text": "", "tooltip": "系統已是最新狀態", "class": "updated"}'
  write_cache_atomic "$OUTPUT"
  echo "$OUTPUT"
  exit 0
fi

# 標記當前有更新存在（給 show_if 條件偵測）
touch "$FLAG_FILE"

# 組合 Tooltip 清單
TOOLTIP="📦 待更新總數: $TOTAL_COUNT (官方: $OFFICIAL_COUNT | AUR: $AUR_COUNT)"

# 官方套件：只取前 5 個、僅保留套件名稱
if [ "$OFFICIAL_COUNT" -gt 0 ]; then
  OFFICIAL_NAMES=$(printf '%s\n' "$OFFICIAL_UPDATES" | awk '{print $1}' | head -n 5)
  TOOLTIP+=$'\n\n[官方套件]\n'"$OFFICIAL_NAMES"
  if [ "$OFFICIAL_COUNT" -gt 5 ]; then
    TOOLTIP+=$'\n...等共 '"$OFFICIAL_COUNT"' 個套件'
  fi
fi

# AUR 套件：全部顯示、僅保留套件名稱
if [ "$AUR_COUNT" -gt 0 ]; then
  AUR_NAMES=$(printf '%s\n' "$AUR_UPDATES" | awk '{print $1}')
  TOOLTIP+=$'\n\n[AUR 套件]\n'"$AUR_NAMES"
fi

# 依據數量區分 class
if [ "$TOTAL_COUNT" -ge 25 ]; then
  CLASS="critical"
elif [ "$TOTAL_COUNT" -ge 10 ]; then
  CLASS="warning"
else
  CLASS="normal"
fi

# 輸出 JSON 快取
OUTPUT=$(jq -cn \
  --arg text "󰏔 $TOTAL_COUNT" \
  --arg alt "$TOTAL_COUNT" \
  --arg tooltip "$TOOLTIP" \
  --arg class "$CLASS" \
  '{"text": $text, "alt": $alt, "tooltip": $tooltip, "class": $class}')

write_cache_atomic "$OUTPUT"
echo "$OUTPUT"
