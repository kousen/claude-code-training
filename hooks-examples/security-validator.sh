#!/bin/bash
# PreToolUse Hook: Security validation before file writes
#
# Runs before Write/Edit and checks the new content for hardcoded secrets.
# Claude Code sends the tool call as JSON on stdin. To block it, the hook
# exits with code 2 and writes the reason to stderr, which goes back to Claude.
# Any other non-zero exit code is a non-blocking error. Requires jq.
#
# Configuration in ~/.claude/settings.json:
# {
#   "hooks": {
#     "PreToolUse": [
#       {
#         "matcher": "Write|Edit",
#         "hooks": [
#           { "type": "command", "command": "~/.claude/hooks/security-validator.sh" }
#         ]
#       }
#     ]
#   }
# }

INPUT=$(cat)
FILE_PATH=$(jq -r '.tool_input.file_path // empty' <<< "$INPUT")
# Write sends the whole file as content; Edit sends the replacement as new_string
CONTENT=$(jq -r '.tool_input.content // .tool_input.new_string // empty' <<< "$INPUT")

# Nothing to check
if [ -z "$CONTENT" ]; then
    exit 0
fi

TEMP_FILE=$(mktemp)
printf '%s\n' "$CONTENT" > "$TEMP_FILE"

# Security checks
VIOLATIONS=()

# Check 1: Hardcoded secrets patterns
if grep -qiE "(password|passwd|pwd|secret|api[_-]?key|token|auth)['\"]?\s*[=:]\s*['\"][^'\"]{8,}" "$TEMP_FILE" 2>/dev/null; then
    # Allow if marked as safe
    if ! grep -q "# pragma: allowlist secret" "$TEMP_FILE"; then
        VIOLATIONS+=("⚠️  Potential hardcoded secret detected")
    fi
fi

# Check 2: AWS/Cloud credentials
if grep -qE "(AKIA|aws_access_key_id|aws_secret_access_key)" "$TEMP_FILE" 2>/dev/null; then
    VIOLATIONS+=("🔒 AWS credentials detected")
fi

# Check 3: Private keys
if grep -q "BEGIN.*PRIVATE KEY" "$TEMP_FILE" 2>/dev/null; then
    VIOLATIONS+=("🔑 Private key detected")
fi

# Check 4: Database connection strings with passwords
if grep -qiE "(mysql|postgres|mongodb)://[^:]+:[^@]+@" "$TEMP_FILE" 2>/dev/null; then
    VIOLATIONS+=("🗄️  Database connection string with password")
fi

# Check 5: JWT tokens
if grep -qE "eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\." "$TEMP_FILE" 2>/dev/null; then
    VIOLATIONS+=("🎫 JWT token detected")
fi

# Check 6: Generic base64-encoded secrets (common pattern)
if grep -qE "secret.*=.*['\"][A-Za-z0-9+/]{40,}={0,2}['\"]" "$TEMP_FILE" 2>/dev/null; then
    VIOLATIONS+=("🔐 Base64-encoded secret pattern detected")
fi

rm -f "$TEMP_FILE"

# Report violations on stderr, which Claude Code passes back to Claude
if [ ${#VIOLATIONS[@]} -gt 0 ]; then
    {
        echo "❌ Security Validation Failed for: $FILE_PATH"
        echo ""
        echo "The following security issues were detected:"
        for violation in "${VIOLATIONS[@]}"; do
            echo "  $violation"
        done
        echo ""
        echo "Recommendations:"
        echo "  1. Use environment variables: os.getenv('SECRET_KEY')"
        echo "  2. Use configuration files outside version control"
        echo "  3. Use secrets management: AWS Secrets Manager, HashiCorp Vault"
        echo "  4. Add '# pragma: allowlist secret' if this is a false positive"
    } >&2

    # Exit code 2 blocks the tool call
    exit 2
fi

# All checks passed
exit 0
