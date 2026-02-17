#!/bin/bash
# Checkpoint Validation Hook
# Validates that /checkpoint produced the expected output files
# Order: context tape first (most critical), then session summary, then state file cleanup

set -e

PROJECT_DIR="$(pwd)"
CONTEXT_DIR=".project/archive/contexts"
SESSION_DIR=".project/archive/sessions"
STATE_FILE=".project/.checkpoint_state"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}Validating checkpoint output...${NC}"
echo

errors=0

# Check context tape FIRST (most critical artifact)
latest_context=$(ls -1 "$CONTEXT_DIR"/*.md 2>/dev/null | sort | tail -n1)

if [[ -z "$latest_context" ]]; then
    echo -e "  ${RED}✗${NC} No context tape found in $CONTEXT_DIR/"
    ((errors++))
else
    echo -e "  ${GREEN}✓${NC} Context tape: $(basename "$latest_context")"

    # Check format markers
    if grep -q "^USER:" "$latest_context"; then
        echo -e "  ${GREEN}✓${NC} USER: markers present"
    else
        echo -e "  ${YELLOW}⚠${NC}  No USER: markers found — may be incorrectly formatted"
    fi

    if grep -q "^CLAUDE:" "$latest_context"; then
        echo -e "  ${GREEN}✓${NC} CLAUDE: markers present"
    else
        echo -e "  ${YELLOW}⚠${NC}  No CLAUDE: markers found — may be incorrectly formatted"
    fi
fi

echo

# Check session summary
latest_session=$(ls -1 "$SESSION_DIR"/*.md 2>/dev/null | sort | tail -n1)

if [[ -z "$latest_session" ]]; then
    echo -e "  ${RED}✗${NC} No session summary found in $SESSION_DIR/"
    ((errors++))
else
    echo -e "  ${GREEN}✓${NC} Session summary: $(basename "$latest_session")"

    # Check required sections
    for section in "## Changed" "## Next"; do
        if grep -q "^$section" "$latest_session"; then
            echo -e "  ${GREEN}✓${NC} $section section present"
        else
            echo -e "  ${RED}✗${NC} $section section missing"
            ((errors++))
        fi
    done

    # Word count check
    word_count=$(wc -w < "$latest_session")
    if [[ $word_count -lt 50 ]]; then
        echo -e "  ${YELLOW}⚠${NC}  Session summary is very brief ($word_count words)"
    elif [[ $word_count -gt 500 ]]; then
        echo -e "  ${YELLOW}⚠${NC}  Session summary is long ($word_count words) — target is 200-400"
    else
        echo -e "  ${GREEN}✓${NC} Session summary length: $word_count words"
    fi
fi

echo

# Verify timestamps match between tape and summary
if [[ -n "$latest_context" && -n "$latest_session" ]]; then
    context_ts=$(basename "$latest_context")
    session_ts=$(basename "$latest_session")
    if [[ "$context_ts" == "$session_ts" ]]; then
        echo -e "  ${GREEN}✓${NC} Timestamps match"
    else
        echo -e "  ${YELLOW}⚠${NC}  Timestamp mismatch: tape=$context_ts summary=$session_ts"
    fi
fi

# Check that state file was cleaned up (checkpoint completed fully)
if [[ -f "$STATE_FILE" ]]; then
    echo -e "  ${RED}✗${NC} State file still exists — checkpoint did not complete fully"
    echo -e "       Run /checkpoint-resume to finish"
    ((errors++))
else
    echo -e "  ${GREEN}✓${NC} State file cleaned up"
fi

echo

# Metrics
echo -e "${BLUE}Metrics:${NC}"
session_count=$(ls -1 "$SESSION_DIR"/*.md 2>/dev/null | wc -l || echo "0")
context_count=$(ls -1 "$CONTEXT_DIR"/*.md 2>/dev/null | wc -l || echo "0")
plan_count=$(find .project/plans -maxdepth 1 -name "*.md" 2>/dev/null | wc -l || echo "0")
echo "  Context tapes: $context_count"
echo "  Session archives: $session_count"
echo "  Active plans: $plan_count"

echo

if [[ $errors -gt 0 ]]; then
    echo -e "${RED}Checkpoint validation failed ($errors error(s))${NC}"
    exit 1
fi

echo -e "${GREEN}Checkpoint validation passed${NC}"
