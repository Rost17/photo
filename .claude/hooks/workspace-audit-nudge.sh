#!/usr/bin/env bash
AUDIT_TS="${CLAUDE_PROJECT_DIR:-.}/_workspace/patterns/last-efficiency-audit.txt"
if [ ! -f "$AUDIT_TS" ] || [ "$(( ( $(date +%s) - $(date -r "$AUDIT_TS" +%s 2>/dev/null || echo 0) ) / 86400 ))" -ge 30 ]; then
  echo "Reminder: workspace audit due (>30 days since last) — run /workspace-audit"
fi
exit 0
