#!/usr/bin/env bash

# 1. 尋找 agy CLI
AGY_BIN=$(command -v agy 2>/dev/null)
if [[ -z "$AGY_BIN" && -x "$HOME/.local/bin/agy" ]]; then
  AGY_BIN="$HOME/.local/bin/agy"
fi

if [[ -z "$AGY_BIN" ]]; then
  echo '{"text":"--","tooltip":"未找到 agy CLI","class":"error"}'
  exit 0
fi

# 2. 檢查短時配額回應快取 (25 秒，搭配 flock 避免 ironbar 的 bar 與 tooltip 同時重複呼叫 agy)
QUOTA_CACHE="/tmp/gemini_quota_summary_${UID}.json"
LOCK_FILE="/tmp/gemini_quota_summary_${UID}.lock"
RESPONSE=""
ERROR_MSG=""

is_valid_response() {
  local data="$1"
  [[ -n "$data" ]] && printf '%s\n' "$data" | jq -e '((.command.data.groups // []) | length) > 0' >/dev/null 2>&1
}

read_fresh_cache() {
  if [[ -f "$QUOTA_CACHE" ]]; then
    local cache_age
    cache_age=$(( $(date +%s) - $(date -r "$QUOTA_CACHE" +%s 2>/dev/null || echo 0) ))
    if (( cache_age < 25 )); then
      local cached
      cached=$(cat "$QUOTA_CACHE" 2>/dev/null)
      if is_valid_response "$cached"; then
        RESPONSE="$cached"
        return 0
      fi
    fi
  fi
  return 1
}

if ! read_fresh_cache; then
  exec 9>"$LOCK_FILE"
  flock -w 10 9 2>/dev/null || true

  # 取得鎖後再次確認是否已有另一行程更新快取
  if ! read_fresh_cache; then
    ERR_TMP=$(mktemp)
    RAW_OUT=$(timeout 15 "$AGY_BIN" usage --json 2>"$ERR_TMP")
    ERR_OUT=$(cat "$ERR_TMP" 2>/dev/null)
    rm -f "$ERR_TMP"

    if is_valid_response "$RAW_OUT"; then
      RESPONSE="$RAW_OUT"
      TMP_CACHE="${QUOTA_CACHE}.tmp.$$"
      if printf '%s\n' "$RESPONSE" > "$TMP_CACHE" 2>/dev/null; then
        mv -f "$TMP_CACHE" "$QUOTA_CACHE" 2>/dev/null || rm -f "$TMP_CACHE"
      fi
    else
      ERROR_MSG="${ERR_OUT:-$RAW_OUT}"
      if [[ -f "$QUOTA_CACHE" ]]; then
        CACHED=$(cat "$QUOTA_CACHE" 2>/dev/null)
        if is_valid_response "$CACHED"; then
          RESPONSE="$CACHED"
        fi
      fi
    fi
  fi

  flock -u 9 2>/dev/null || true
  exec 9>&-
fi

if [[ -z "$RESPONSE" ]]; then
  if [[ "$ERROR_MSG" == *"sign in"* ]]; then
    echo '{"text":"--","tooltip":"agy 尚未登入，請先執行 agy 登入","class":"idle"}'
  else
    echo '{"text":"--","tooltip":"無法透過 agy 取得配額資訊","class":"error"}'
  fi
  exit 0
fi

# 3. 格式化為 Ironbar JSON
printf '%s\n' "$RESPONSE" | jq -c '
  now as $n |
  def parse_countdown(t):
    if t != null and t != "" then
      (try (t | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601) catch null) as $target |
      if $target != null then
        ($target - $n | floor) as $diff |
        if $diff <= 0 then "重設中"
        else
          ($diff / 86400 | floor) as $d |
          (($diff % 86400) / 3600 | floor) as $h |
          (($diff % 3600) / 60 | floor) as $m |
          if $d > 0 then "\($d)天\($h)時後重設"
          elif $h > 0 then "\($h)時\($m)分後重設"
          else "\($m)分後重設"
          end
        end
      else
        null
      end
    else
      null
    end;

  def reset_str(t):
    parse_countdown(t) as $cd |
    if $cd != null then $cd
    elif t != null and t != "" then t
    else "N/A"
    end;

  def to_pct(f): if f != null then (f * 100 | round) else null end;
  def to_str(v): if v != null then "\(v)%" else "--" end;

  (.command.data.groups // []) as $groups |

  # Gemini Models (用於 Bar 的 5h 百分比與 Wk 顏色判定)
  ([$groups[]? | select(.name == "Gemini Models").buckets[]?]) as $f_buckets |
  ([$f_buckets[]? | select(.id == "gemini-5h" or .window == "5h")][0]) as $f_5h |
  ([$f_buckets[]? | select(.id == "gemini-weekly" or .window == "weekly")][0]) as $f_wk |

  to_pct($f_5h.remaining_fraction) as $f_5h_val |
  to_pct($f_wk.remaining_fraction) as $f_wk_val |
  to_str($f_5h_val) as $f_5h_str |

  # Bar 文字：僅顯示 Gemini 5h 百分比
  $f_5h_str as $bar_text |

  # 樣式計算：依據 Gemini 每週額度 (Wk) 決定顏色 (<=15% 為 critical，<=35% 為 warning)
  ($f_wk_val // 100) as $wk_val |
  (if $wk_val <= 15 then "critical" elif $wk_val <= 35 then "warning" else "normal" end) as $cls |

  # Tooltip 區塊：依照 agy usage 回傳的 groups 與 buckets 動態產生
  (
    [
      $groups[]? |
      select(((.buckets // []) | length) > 0) |
      (
        [
          (.buckets // [])[] |
          {
            order: (if .window == "5h" then 0 elif .window == "weekly" then 1 else 2 end),
            label: (.name // .window // .id // "Quota"),
            pct: to_str(to_pct(.remaining_fraction)),
            reset: (if .reset_time != null and .reset_time != "" then " (\(reset_str(.reset_time)))" else "" end)
          }
        ] | sort_by(.order) | map("• \(.label): \(.pct)\(.reset)") | join("\n")
      ) as $lines |
      "【\(.name // "Unknown")】\n\($lines)"
    ] | join("\n\n")
  ) as $tt_body |

  {
    "text": $bar_text,
    "tooltip": ("Gemini 剩餘配額\n────────────────\n" + (if ($tt_body | length) > 0 then $tt_body else "無配額資料" end)),
    "class": $cls
  }
' 2>/dev/null || echo '{"text":"--","tooltip":"JSON 解析失敗","class":"error"}'
