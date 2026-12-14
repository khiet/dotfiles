#!/bin/sh
# Status line: "<model> · <access path> · <context tokens>/<window> · <session duration> · <git branch> · <session ID>".
# The stdin payload has no auth field, so access is inferred from
# CLAUDE_CODE_USE_BEDROCK; anything else is a Claude subscription.

# One jq pass emits model, context, duration, working dir and session ID,
# one per line;
# a missing field is an empty line, so every read stays aligned.
{
  read -r model
  read -r context
  read -r duration
  read -r dir
  read -r session_id
} <<EOF
$(jq -r '
  def compact_tokens:
    if . >= 1000000 then
      (((. / 1000000 * 10) | round) / 10 | tostring) + "M"
    elif . >= 1000 then
      (((. / 1000 * 10) | round) / 10 | tostring) + "K"
    else
      tostring
    end;

  .model.display_name // "Claude",

  # Tokens, not used_percentage: that percentage is not measured against
  # context_window_size, so pairing the two misstates usage.
  (if .context_window.context_window_size != null then
    "\(.context_window.total_input_tokens // 0 | compact_tokens)/\(.context_window.context_window_size | compact_tokens)"
  else
    ""
  end),

  # Wall-clock time since the session started, e.g. 45s, 12m, 1h05m.
  (if .cost.total_duration_ms == null then
    ""
  else
    .cost.total_duration_ms / 1000 | floor
    | if . >= 3600 then "\(. / 3600 | floor)h\(. % 3600 / 60 | floor | tostring | if length < 2 then "0" + . else . end)m"
      elif . >= 60 then "\(. / 60 | floor)m"
      else "\(.)s"
      end
  end),

  .workspace.current_dir // .cwd // "",

  .session_id // ""
')
EOF

# --no-optional-locks keeps this frequent poll from contending with git index locks.
g() { git --no-optional-locks -C "${dir:-.}" "$@" 2>/dev/null; }

# Empty outside a git repo; a detached HEAD shows its short hash.
branch=$(g symbolic-ref --short -q HEAD || g rev-parse --short HEAD)

if [ -n "$CLAUDE_CODE_USE_BEDROCK" ]; then
  access="Amazon Bedrock"
else
  access="Claude Sub"
fi

line=$model
for part in "$access" "$context" "$duration" "$branch" "$session_id"; do
  if [ -n "$part" ]; then
    line="$line · $part"
  fi
done
printf '%s' "$line"
