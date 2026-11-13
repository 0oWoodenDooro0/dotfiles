#!/usr/bin/env bash

# 1. 尋找 T3 Code / Antigravity 的 Token 憑證檔
TOKEN_FILE=""
for p in "$HOME/.t3/userdata/providers/antigravity"/*/antigravity-acp/acp_token.json; do
  if [[ -f "$p" ]]; then
    TOKEN_FILE="$p"
    break
  fi
done

if [[ -z "$TOKEN_FILE" ]]; then
  echo '{"text":"--","tooltip":"未找到 T3 Code / Antigravity 憑證檔 (acp_token.json)","class":"idle"}'
  exit 0
fi

# 2. 檢查短時配額回應快取 (25 秒，避免 ironbar 的 bar 與 tooltip 在 30 秒週期內重複發送請求)
QUOTA_CACHE="/tmp/gemini_quota_summary_${UID}.json"
RESPONSE=""

if [[ -f "$QUOTA_CACHE" ]]; then
  CACHE_AGE=$(( $(date +%s) - $(date -r "$QUOTA_CACHE" +%s 2>/dev/null || echo 0) ))
  if (( CACHE_AGE < 25 )); then
    RESPONSE=$(cat "$QUOTA_CACHE" 2>/dev/null)
  fi
fi

# 3. 若無快取或快取過期，透過 Google OAuth 與 Cloud Code PA 取得最新配額
if [[ -z "$RESPONSE" || "$RESPONSE" != *"groups"* ]]; then
  TOKEN_CACHE="/tmp/gemini_quota_token_${UID}.json"
  ACCESS_TOKEN=""
  NOW=$(date +%s)

  if [[ -f "$TOKEN_CACHE" ]]; then
    EXPIRES_AT=$(jq -r '.expires_at // 0' "$TOKEN_CACHE" 2>/dev/null)
    if (( EXPIRES_AT > NOW + 60 )); then
      ACCESS_TOKEN=$(jq -r '.access_token // empty' "$TOKEN_CACHE" 2>/dev/null)
    fi
  fi

  fetch_access_token() {
    local cid csec rtok resp
    cid=$(jq -r '.client_id // empty' "$TOKEN_FILE" 2>/dev/null)
    csec=$(jq -r '.client_secret // empty' "$TOKEN_FILE" 2>/dev/null)
    rtok=$(jq -r '.refresh_token // empty' "$TOKEN_FILE" 2>/dev/null)

    if [[ -z "$rtok" ]]; then
      return 1
    fi

    resp=$(curl -s -m 5 -X POST "https://oauth2.googleapis.com/token" \
      -H "Content-Type: application/x-www-form-urlencoded" \
      --data-urlencode "client_id=${cid}" \
      --data-urlencode "client_secret=${csec}" \
      --data-urlencode "refresh_token=${rtok}" \
      --data-urlencode "grant_type=refresh_token" 2>/dev/null)

    local tok exp
    tok=$(echo "$resp" | jq -r '.access_token // empty' 2>/dev/null)
    exp=$(echo "$resp" | jq -r '.expires_in // 3600' 2>/dev/null)

    if [[ -n "$tok" ]]; then
      ACCESS_TOKEN="$tok"
      jq -n --arg t "$tok" --argjson e "$(( $(date +%s) + exp ))" \
        '{access_token: $t, expires_at: $e}' > "$TOKEN_CACHE" 2>/dev/null
      return 0
    fi
    return 1
  }

  if [[ -z "$ACCESS_TOKEN" ]]; then
    if ! fetch_access_token; then
      echo '{"text":"--","tooltip":"無法更新 Google OAuth Access Token","class":"error"}'
      exit 0
    fi
  fi

  PROJECT_ID=$(jq -r '.project_id // empty' "$TOKEN_FILE" 2>/dev/null)
  BODY="{}"
  if [[ -n "$PROJECT_ID" && "$PROJECT_ID" != "null" ]]; then
    BODY=$(jq -nc --arg pid "$PROJECT_ID" '{"project": $pid}')
  fi

  ENDPOINTS=(
    "https://daily-cloudcode-pa.googleapis.com/v1internal:retrieveUserQuotaSummary"
    "https://cloudcode-pa.googleapis.com/v1internal:retrieveUserQuotaSummary"
  )

  for EP in "${ENDPOINTS[@]}"; do
    RESP=$(curl -s -m 4 -X POST "$EP" \
      -H "Authorization: Bearer $ACCESS_TOKEN" \
      -H "User-Agent: antigravity/hub/2.24.0 (aidev_client; os_type=linux; arch=x86_64; cl=963137146)" \
      -H "Content-Type: application/json" \
      -d "$BODY" 2>/dev/null)

    if [[ "$RESP" == *"groups"* ]]; then
      RESPONSE="$RESP"
      break
    elif [[ "$RESP" == *"UNAUTHENTICATED"* || "$RESP" == *"401"* ]]; then
      rm -f "$TOKEN_CACHE"
      if fetch_access_token; then
        RESP=$(curl -s -m 4 -X POST "$EP" \
          -H "Authorization: Bearer $ACCESS_TOKEN" \
          -H "User-Agent: antigravity/hub/2.24.0 (aidev_client; os_type=linux; arch=x86_64; cl=963137146)" \
          -H "Content-Type: application/json" \
          -d "$BODY" 2>/dev/null)
        if [[ "$RESP" == *"groups"* ]]; then
          RESPONSE="$RESP"
          break
        fi
      fi
    fi
  done

  if [[ -n "$RESPONSE" && "$RESPONSE" == *"groups"* ]]; then
    echo "$RESPONSE" > "$QUOTA_CACHE"
  elif [[ -f "$QUOTA_CACHE" ]]; then
    RESPONSE=$(cat "$QUOTA_CACHE" 2>/dev/null)
  fi
fi

if [[ -z "$RESPONSE" || "$RESPONSE" != *"groups"* ]]; then
  echo '{"text":"--","tooltip":"無法連線至 Google 配額服務","class":"error"}'
  exit 0
fi

# 4. 格式化為 Ironbar JSON
echo "$RESPONSE" | jq -c '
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

  # Gemini Models (用於 Bar 的 5h 百分比與 Wk 顏色判定)
  ([(.groups // .response.groups // [])[]? | select(.displayName == "Gemini Models").buckets[]?]) as $f_buckets |
  ([$f_buckets[]? | select(.bucketId == "gemini-5h")][0]) as $f_5h |
  ([$f_buckets[]? | select(.bucketId == "gemini-weekly")][0]) as $f_wk |

  to_pct($f_5h.remainingFraction) as $f_5h_val |
  to_pct($f_wk.remainingFraction) as $f_wk_val |
  to_str($f_5h_val) as $f_5h_str |

  # Bar 文字：僅顯示 Gemini 5h 百分比
  $f_5h_str as $bar_text |

  # 樣式計算：依據 Gemini 每週額度 (Wk) 決定顏色 (<=15% 為 critical，<=35% 為 warning)
  ($f_wk_val // 100) as $wk_val |
  (if $wk_val <= 15 then "critical" elif $wk_val <= 35 then "warning" else "normal" end) as $cls |

  # Tooltip 區塊：依照 API 回傳的 groups 與 buckets 動態產生
  (
    [
      (.groups // .response.groups // [])[]? |
      select(((.buckets // []) | length) > 0) |
      (
        [
          (.buckets // [])[] |
          {
            order: (if .window == "5h" then 0 elif .window == "weekly" then 1 else 2 end),
            label: (.displayName // .window // .bucketId // "Quota"),
            pct: to_str(to_pct(.remainingFraction)),
            reset: (if .resetTime != null and .resetTime != "" then " (\(reset_str(.resetTime)))" else "" end)
          }
        ] | sort_by(.order) | map("• \(.label): \(.pct)\(.reset)") | join("\n")
      ) as $lines |
      "【\(.displayName // "Unknown")】\n\($lines)"
    ] | join("\n\n")
  ) as $tt_body |

  {
    "text": $bar_text,
    "tooltip": ("Gemini 剩餘配額\n────────────────\n" + (if ($tt_body | length) > 0 then $tt_body else "無配額資料" end)),
    "class": $cls
  }
' 2>/dev/null || echo '{"text":"--","tooltip":"JSON 解析失敗","class":"error"}'
