#!/usr/bin/env bash
# Watch a driven session through Herdr.
#
#   watch.sh turn <agent> <status-file>
#     Waits until the agent settles (idle, done or blocked), however long it
#     works, then prints its Herdr status and the content of its status file.
#
#   watch.sh user <agent> <timeout-ms>
#     After the agent asked the user something: prints "answered" as soon as
#     the agent starts working again (someone typed in its pane), "timeout"
#     if nothing happened within <timeout-ms>. 0 waits forever.
set -uo pipefail

mode=$1 agent=$2

status() { herdr agent get "$agent" | command jq -r '.result.agent.agent_status'; }

case "$mode" in
  turn)
    file=$3
    # A settled state reached before the prompt took effect would end the
    # wait at once: give the agent a moment to start working.
    sleep 5
    until herdr agent wait "$agent" --timeout 300000 >/dev/null 2>&1; do :; done
    echo "herdr: $(status)"
    echo "status-file: $(cat "$file" 2>/dev/null || echo '<absent>')"
    ;;
  user)
    ms=$3
    if [ "$ms" = 0 ]; then
      until herdr agent wait "$agent" --until working --timeout 300000 >/dev/null 2>&1; do :; done
      echo answered
    elif herdr agent wait "$agent" --until working --timeout "$ms" >/dev/null 2>&1; then
      echo answered
    else
      echo timeout
    fi
    ;;
  *)
    echo "usage: watch.sh turn <agent> <status-file> | user <agent> <timeout-ms>" >&2
    exit 2
    ;;
esac
