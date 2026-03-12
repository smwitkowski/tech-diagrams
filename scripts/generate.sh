#!/bin/bash
# Generate a technical diagram via Gemini 3.1 Flash Image Preview
# Usage: ./generate.sh <prompt_file.json> <output.png> [model]
#
# Expects GEMINI_API_KEY in environment.
# prompt_file.json must contain a valid Gemini generateContent request body.

set -euo pipefail

PROMPT_FILE="${1:?Usage: generate.sh <prompt_file.json> <output.png> [model]}"
OUTPUT_FILE="${2:?Usage: generate.sh <prompt_file.json> <output.png> [model]}"
MODEL="${3:-gemini-3.1-flash-image-preview}"
API_KEY="${GEMINI_API_KEY:?Set GEMINI_API_KEY}"

echo "Generating diagram with ${MODEL}..."
echo "Prompt file: ${PROMPT_FILE}"
echo "Output: ${OUTPUT_FILE}"

RESPONSE=$(curl -s -X POST \
  "https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent?key=${API_KEY}" \
  -H "Content-Type: application/json" \
  -d @"${PROMPT_FILE}" 2>&1)

# Check for API errors
if echo "$RESPONSE" | python3 -c "import sys,json; d=json.load(sys.stdin); sys.exit(0 if 'candidates' in d else 1)" 2>/dev/null; then
  echo "$RESPONSE" | python3 -c "
import sys, json, base64
data = json.load(sys.stdin)
found_image = False
for part in data['candidates'][0]['content']['parts']:
    if 'inlineData' in part:
        img = base64.b64decode(part['inlineData']['data'])
        with open('${OUTPUT_FILE}', 'wb') as f:
            f.write(img)
        print(f'Saved: ${OUTPUT_FILE} ({len(img):,} bytes)')
        found_image = True
    elif 'text' in part:
        print(part['text'][:500])
if not found_image:
    print('WARNING: No image data in response')
    sys.exit(1)
"
else
  echo "ERROR: API call failed"
  echo "$RESPONSE" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    if 'error' in d:
        print(f\"Status: {d['error'].get('code', 'unknown')}\")
        print(f\"Message: {d['error'].get('message', 'unknown')}\")
    else:
        print(json.dumps(d, indent=2)[:500])
except:
    print(sys.stdin.read()[:500])
" 2>/dev/null || echo "$RESPONSE" | head -c 500
  exit 1
fi
