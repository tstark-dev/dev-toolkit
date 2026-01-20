#!/bin/bash
# Session Checkpoint Script
# Validates and synchronizes session checkpoint for continuity across sessions

set -e

PROJECT_DIR="$(pwd)"
CHECKPOINT_FILE=".project/session-checkpoint.md"
SESSION_FILE=".project/session.yaml"
SESSION_BACKUP=".project/session.yaml.backup"
CHECKPOINT_ARCHIVE=".project/checkpoints"

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🔍 Testing and syncing session checkpoint...${NC}"
echo

# Create archive directory if it doesn't exist
mkdir -p "$CHECKPOINT_ARCHIVE"

# Check required files exist
echo -e "${BLUE}📁 Checking required files...${NC}"
required_files=(
    "$SESSION_FILE"
)

# Checkpoint file might not exist on first run
if [[ ! -f "$CHECKPOINT_FILE" ]]; then
    echo -e "  ${YELLOW}⚠️  $CHECKPOINT_FILE not found${NC}"
    echo -e "  ${YELLOW}ℹ️  This appears to be the first checkpoint${NC}"
    echo -e "  ${YELLOW}ℹ️  Claude should create $CHECKPOINT_FILE with required sections${NC}"
    echo
    echo -e "${YELLOW}📋 Required sections for checkpoint:${NC}"
    echo "  • ## The Story So Far"
    echo "  • ## What We've Accomplished This Session"
    echo "  • ## Where We Are Now"
    echo "  • ## What Needs to Happen Next"
    echo "  • ## Open Questions"
    echo "  • ## Important Context for Next Session"
    echo "  • ## Latest Progress"
    echo
    exit 0
fi

missing_files=0
for file in "${required_files[@]}"; do
    if [[ -f "$file" ]]; then
        echo -e "  ${GREEN}✓${NC} $file"
    else
        echo -e "  ${RED}✗${NC} $file (MISSING)"
        ((missing_files++))
    fi
done

if [[ $missing_files -gt 0 ]]; then
    echo
    echo -e "${RED}❌ Missing $missing_files required file(s)${NC}"
    exit 1
fi

echo

# Check checkpoint file has required sections
echo -e "${BLUE}📋 Checking checkpoint sections...${NC}"
required_sections=(
    "## The Story So Far"
    "## What We've Accomplished This Session"
    "## Where We Are Now"
    "## What Needs to Happen Next"
    "## Open Questions"
    "## Important Context for Next Session"
    "## Latest Progress"
)

missing_sections=0
for section in "${required_sections[@]}"; do
    if grep -q "^$section" "$CHECKPOINT_FILE"; then
        echo -e "  ${GREEN}✓${NC} $section"
    else
        echo -e "  ${YELLOW}✗${NC} $section (MISSING)"
        ((missing_sections++))
    fi
done

if [[ $missing_sections -gt 0 ]]; then
    echo
    echo -e "${YELLOW}⚠️  Missing $missing_sections section(s) - checkpoint may be incomplete${NC}"
fi

echo

# Check session.yaml has key fields
echo -e "${BLUE}🔧 Checking session.yaml structure...${NC}"
required_fields=(
    "focus:"
    "decisions:"
    "next:"
)

missing_fields=0
for field in "${required_fields[@]}"; do
    if grep -q "^$field" "$SESSION_FILE"; then
        echo -e "  ${GREEN}✓${NC} $field"
    else
        echo -e "  ${RED}✗${NC} $field (MISSING)"
        ((missing_fields++))
    fi
done

if [[ $missing_fields -gt 0 ]]; then
    echo
    echo -e "${RED}❌ Missing $missing_fields field(s) in session.yaml${NC}"
    exit 1
fi

echo

# Count decisions made
decision_count=$(grep -c "^  - q:" "$SESSION_FILE" || true)
echo -e "${BLUE}📊 Metrics:${NC}"
echo "  • Decisions documented: $decision_count"

# Count implementation plans
plan_count=$(find .project/plans -name "*.md" 2>/dev/null | wc -l || echo "0")
echo "  • Implementation plans: $plan_count"

# Word count of checkpoint (indicator of detail)
checkpoint_words=$(wc -w < "$CHECKPOINT_FILE")
echo "  • Checkpoint detail: $checkpoint_words words"

# Count previous checkpoints
archive_count=$(ls -1 "$CHECKPOINT_ARCHIVE" 2>/dev/null | wc -l || echo "0")
echo "  • Archived checkpoints: $archive_count"

echo

# Provide assessment
echo -e "${BLUE}✨ Assessment:${NC}"
if [[ $decision_count -eq 0 ]]; then
    echo -e "  ${YELLOW}ℹ️  No decisions documented yet${NC}"
elif [[ $decision_count -lt 3 ]]; then
    echo -e "  ${YELLOW}⚠️  Few decisions documented ($decision_count) - may need more context${NC}"
elif [[ $decision_count -ge 3 && $decision_count -lt 7 ]]; then
    echo -e "  ${GREEN}✓${NC} Good decision tracking ($decision_count decisions)"
else
    echo -e "  ${GREEN}✅ Excellent decision tracking ($decision_count decisions)${NC}"
fi

if [[ $checkpoint_words -lt 500 ]]; then
    echo -e "  ${YELLOW}⚠️  Checkpoint is brief ($checkpoint_words words) - may lack detail${NC}"
elif [[ $checkpoint_words -ge 500 && $checkpoint_words -lt 1500 ]]; then
    echo -e "  ${GREEN}✓${NC} Good checkpoint detail ($checkpoint_words words)"
else
    echo -e "  ${GREEN}✅ Comprehensive checkpoint ($checkpoint_words words)${NC}"
fi

if [[ $plan_count -eq 0 ]]; then
    echo -e "  ${YELLOW}ℹ️  No implementation plans yet${NC}"
elif [[ $plan_count -lt 3 ]]; then
    echo -e "  ${GREEN}✓${NC} Planning started ($plan_count plans)"
else
    echo -e "  ${GREEN}✅ Multiple plans created ($plan_count plans)${NC}"
fi

echo

# Archive current checkpoint with timestamp
timestamp=$(date +%Y-%m-%d-%H%M)
archive_file="$CHECKPOINT_ARCHIVE/checkpoint-$timestamp.md"
echo -e "${BLUE}🔄 Archiving current checkpoint...${NC}"
cp "$CHECKPOINT_FILE" "$archive_file"
echo -e "  ${GREEN}✓${NC} Archived to: $archive_file"

echo

echo -e "${BLUE}🔄 Syncing session.yaml with checkpoint...${NC}"

# Backup session.yaml
cp "$SESSION_FILE" "$SESSION_BACKUP"
echo -e "  ${GREEN}✓${NC} Created backup: $SESSION_BACKUP"

# Extract next steps from "What Needs to Happen Next" section
if grep -q "## What Needs to Happen Next" "$CHECKPOINT_FILE"; then
    echo "  • Extracting next steps from checkpoint..."

    # Extract items between "What Needs to Happen Next" and next section
    # Look for numbered lists (1. 2. 3.) or bullet points (- * +)
    next_steps=$(sed -n '/## What Needs to Happen Next/,/^## /p' "$CHECKPOINT_FILE" | \
                 grep -E '^[0-9]+\.|^[-*+] ' | \
                 sed 's/^[0-9]\+\. /  - "/' | \
                 sed 's/^[-*+] /  - "/' | \
                 sed 's/$/"/')

    if [[ -n "$next_steps" ]]; then
        step_count=$(echo "$next_steps" | wc -l)

        # Build the new next: section
        echo "next:" > /tmp/new_next.yaml
        echo "$next_steps" >> /tmp/new_next.yaml
        echo "" >> /tmp/new_next.yaml

        # Replace next: section in session.yaml
        # Extract everything before next:
        sed -n '1,/^next:$/p' "$SESSION_FILE" | head -n -1 > /tmp/session_new.yaml

        # Add new next: section
        cat /tmp/new_next.yaml >> /tmp/session_new.yaml

        # Skip old next: section and add everything from notes: onward
        sed -n '/^notes:/,$p' "$SESSION_FILE" >> /tmp/session_new.yaml

        # Replace original
        mv /tmp/session_new.yaml "$SESSION_FILE"

        # Update focus.plan_ref to point to checkpoint
        sed -i 's|plan_ref: .*|plan_ref: .project/session-checkpoint.md|' "$SESSION_FILE"

        # Update last_updated timestamp
        current_timestamp=$(date -Iseconds)
        sed -i "s|last_updated: .*|last_updated: \"$current_timestamp\"|" "$SESSION_FILE"
        sed -i "s|update_source: .*|update_source: \"checkpoint\"|" "$SESSION_FILE"

        echo -e "  ${GREEN}✓${NC} Updated next: field with $step_count steps"
        echo -e "  ${GREEN}✓${NC} Updated focus.plan_ref to checkpoint"
        echo -e "  ${GREEN}✓${NC} Updated timestamps"

        # Cleanup
        rm -f /tmp/new_next.yaml
    else
        echo -e "  ${YELLOW}⚠️  No next steps found in checkpoint${NC}"
    fi
else
    echo -e "  ${YELLOW}⚠️  'What Needs to Happen Next' section not found in checkpoint${NC}"
fi

echo

echo -e "${GREEN}✅ Checkpoint test and sync complete!${NC}"
echo
echo -e "${BLUE}📖 Next session will:${NC}"
echo "   1. Read .project/session-checkpoint.md (comprehensive context)"
echo "   2. Read .project/session.yaml (synced next steps)"
echo "   3. Start from latest progress with full context"
echo
echo -e "${BLUE}💾 Files:${NC}"
echo "   • Current checkpoint: $CHECKPOINT_FILE"
echo "   • Archived checkpoint: $archive_file"
echo "   • Session backup: $SESSION_BACKUP"
echo
