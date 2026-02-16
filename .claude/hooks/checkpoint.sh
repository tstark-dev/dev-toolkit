#!/bin/bash
# Checkpoint Validation Hook
# Validates that /checkpoint produced the expected output files

set -e

PROJECT_DIR="$(pwd)"
SESSION_DIR=".project/archive/sessions"
CONTEXT_DIR=".project/archive/contexts"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}Validating checkpoint output...${NC}"
echo

errors=0

# Find latest session summary (most recent file by name sort)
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

# Find latest context tape (should match session timestamp)
latest_context=$(ls -1 "$CONTEXT_DIR"/*.md 2>/dev/null | sort | tail -n1)

if [[ -z "$latest_context" ]]; then
    echo -e "  ${RED}✗${NC} No context tape found in $CONTEXT_DIR/"
    ((errors++))
else
    echo -e "  ${GREEN}✓${NC} Context tape: $(basename "$latest_context")"

    # Verify timestamps match
    if [[ -n "$latest_session" ]]; then
        session_ts=$(basename "$latest_session")
        context_ts=$(basename "$latest_context")
        if [[ "$session_ts" == "$context_ts" ]]; then
            echo -e "  ${GREEN}✓${NC} Timestamps match"
        else
            echo -e "  ${YELLOW}⚠${NC}  Timestamp mismatch: session=$session_ts context=$context_ts"
        fi
    fi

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

# Metrics
echo -e "${BLUE}Metrics:${NC}"
session_count=$(ls -1 "$SESSION_DIR"/*.md 2>/dev/null | wc -l || echo "0")
context_count=$(ls -1 "$CONTEXT_DIR"/*.md 2>/dev/null | wc -l || echo "0")
plan_count=$(find .project/plans -maxdepth 1 -name "*.md" 2>/dev/null | wc -l || echo "0")
echo "  Session archives: $session_count"
echo "  Context tapes: $context_count"
echo "  Active plans: $plan_count"

echo

if [[ $errors -gt 0 ]]; then
    echo -e "${RED}Checkpoint validation failed ($errors error(s))${NC}"
    exit 1
fi

echo -e "${GREEN}Checkpoint validation passed${NC}"
