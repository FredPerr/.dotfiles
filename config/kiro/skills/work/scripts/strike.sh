#!/bin/sh
# Prints the text with a combining strikethrough (U+0336) after every character but spaces.
# Slack ignores ~text~ and ~~text~~ in pasted text, but shows combining characters.
# Usage: strike.sh "<text>"
python3 -c 'import sys; print("".join(c if c == " " else c + "\u0336" for c in sys.argv[1]))' "$1"
