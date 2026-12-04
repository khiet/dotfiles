#!/bin/sh
# Status line: "<model> · <access path> · <context tokens>/<window> · <session duration>".
# The stdin payload has no auth field, so access is inferred from
# CLAUDE_CODE_USE_BEDROCK; anything else is a Claude subscription.
input=$(cat)

model=$(printf '%s' "$input" | jq -r '.model.display_name // "Claude"')
context=$(printf '%s' "$input" | jq -r '
  def compact_tokens:
    if . >= 1000000 then
      (((. / 1000000 * 10) | round) / 10 | tostring) + "M"
    elif . >= 1000 then
      (((. / 1000 * 10) | round) / 10 | tostring) + "K"
    else
      tostring
    end;

  # Tokens, not used_percentage: that percentage is not measured against
  # context_window_size, so pairing the two misstates usage.
  if .context_window.context_window_size != null then
    "\(.context_window.total_input_tokens // 0 | compact_tokens)/\(.context_window.context_window_size | compact_tokens)"
  else
    empty
  end
')
# Wall-clock time since the session started, e.g. 45s, 12m, 1h05m.
duration=$(printf '%s' "$input" | jq -r '
  (.cost.total_duration_ms // empty) / 1000 | floor
  | if . >= 3600 then "\(. / 3600 | floor)h\(. % 3600 / 60 | floor | tostring | if length < 2 then "0" + . else . end)m"
    elif . >= 60 then "\(. / 60 | floor)m"
    else "\(.)s"
    end
')

if [ -n "$CLAUDE_CODE_USE_BEDROCK" ]; then
  access="Amazon Bedrock"
else
  access="Claude Sub"
fi

printf '%s · %s' "$model" "$access"
if [ -n "$context" ]; then
  printf ' · %s' "$context"
fi
if [ -n "$duration" ]; then
  printf ' · %s' "$duration"
fi
