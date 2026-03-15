#!/bin/bash
# Read JSON input
input=$(cat)
# Extract values using jq
MODEL=$(echo "$input" | jq -r '.model.display_name')
PROJECT_DIR=$(echo "$input" | jq -r '.workspace.project_dir')
PROJECT=$(echo "$PROJECT_DIR" | awk -F/ '{print $NF}')
# Token data from context_window
WINDOW_SIZE=$(echo "$input" | jq -r '.context_window.context_window_size // 200000')
USED_PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0')
# Calculate actual tokens used
TOKENS_USED=$((WINDOW_SIZE * USED_PCT / 100))
# Autocompact buffer (22.5% of window = 45k for 200k window)
AUTOCOMPACT_BUFFER=$((WINDOW_SIZE * 225 / 1000))
# If window is 1M, cap personal limit at 250k, otherwise use dynamic window
if [ "$WINDOW_SIZE" -ge 1000000 ]; then
    PERSONAL_LIMIT=250000
    AUTOCOMPACT_BUFFER=$((PERSONAL_LIMIT * 225 / 1000))
    EFFECTIVE_AVAILABLE=$((PERSONAL_LIMIT - AUTOCOMPACT_BUFFER))
    CAP_INDICATOR="⚡"
else
    EFFECTIVE_AVAILABLE=$((WINDOW_SIZE - AUTOCOMPACT_BUFFER))
    CAP_INDICATOR=""
fi
# Calculate percentage of EFFECTIVE space used
EFFECTIVE_USED_PCT=$((TOKENS_USED * 100 / EFFECTIVE_AVAILABLE))
# Cap at 100% for display
if [ $EFFECTIVE_USED_PCT -gt 100 ]; then
    EFFECTIVE_USED_PCT=100
fi
# Color based on EFFECTIVE usage percentage
if [ $EFFECTIVE_USED_PCT -ge 90 ]; then
    COLOR="🔴"
elif [ $EFFECTIVE_USED_PCT -ge 75 ]; then
    COLOR="🟠"
elif [ $EFFECTIVE_USED_PCT -ge 50 ]; then
    COLOR="🟡"
else
    COLOR="🟢"
fi
# Build directory display: project alone at root, project/subdir when nested
REL_PATH=$(realpath --relative-to="$PROJECT_DIR" "$PWD" 2>/dev/null)
if [ -z "$REL_PATH" ] || [ "$REL_PATH" = "." ]; then
    DIR_DISPLAY="$PROJECT"
else
    DIR_DISPLAY="$PROJECT/$REL_PATH"
fi
# Git branch with status indicator
GIT_BRANCH=""
if git rev-parse --git-dir > /dev/null 2>&1; then
    BRANCH=$(git branch --show-current 2>/dev/null)
    if [ -n "$BRANCH" ]; then
        # Check git status
        UNTRACKED=$(git ls-files --others --exclude-standard 2>/dev/null | wc -l)
        UNCOMMITTED=$(git status --porcelain 2>/dev/null | wc -l)
        # Status dot based on git state
        if [ $UNTRACKED -gt 0 ]; then
            STATUS_DOT="🔴"  # Red for untracked
        elif [ $UNCOMMITTED -gt 0 ]; then
            STATUS_DOT="🟠"  # Orange for uncommitted
        else
            STATUS_DOT="🟢"  # Green for clean
        fi
        GIT_BRANCH=" | $STATUS_DOT 🌿 $BRANCH"
    fi
fi
# Build statusline
printf "[%s] | %s %d%%%s | 📁 %s%s" \
    "$MODEL" \
    "$COLOR" \
    "$EFFECTIVE_USED_PCT" \
    "$CAP_INDICATOR" \
    "$DIR_DISPLAY" \
    "$GIT_BRANCH"