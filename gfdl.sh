#!/usr/bin/env bash
set -euo pipefail

DEBUG=0

debugprint() {
	if [[ DEBUG -eq 1 ]];then
		echo "$1"
	fi
}

if [ $# -lt 1 ]; then
  echo "Usage: $0 <Google-Font-Name>"
  echo "Example: $0 'Roboto Mono'"
  exit 1
fi

FONT_NAME="$1"
URLSAFE_NAME=$(echo "$FONT_NAME" | tr ' ' '+')
PATHSAFE_NAME="$(echo "$FONT_NAME" | tr ' ' '-')"
TARGET_BASE="/usr/share/fonts/gfdl"


if [ ! -d "$TARGET_BASE" ]; then
		debugprint "creating gfdl dirs"
    sudo mkdir -p "$TARGET_BASE"
		sudo chmod 777 "$TARGET_BASE"
fi


API_URL="https://fonts.google.com/download/list?family="$URLSAFE_NAME""

response=$(curl -sL -w "%{http_code}" "$API_URL")
http_status="${response: -3}"     # last 3 chars
body="${response:: -3}"           # except last 3 chars

if [[ "$http_status" -ne 200 ]]; then
    echo "API failed (HTTP $http_status)"
		echo " $body"
    exit 1
fi

# remove anti-json prefix
JSON="$(echo "$body" | tail -n +2)"

debugprint "$JSON"

TARGET_DIR="$TARGET_BASE/$PATHSAFE_NAME"
mkdir -p "$TARGET_DIR"

echo "Installing $FONT_NAME"
export -f debugprint
export DEBUG
jq -c '.manifest.fileRefs[]' <<< "$JSON" \
| parallel -j8 --bar --halt 'now,fail=1' '
    name=$(jq -r ".filename" <<< {})
    url=$(jq -r ".url" <<< {})

    outpath="'"$TARGET_DIR"'/$name"
    mkdir -p "$(dirname "$outpath")"

    curl -sL "$url" -o "$outpath"
'

fc-cache -f

echo "Installed $FONT_NAME in $TARGET_DIR"

