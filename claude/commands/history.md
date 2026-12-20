Please read my global conversation history from `history.jsonl` in the Claude Code config folder (`$CLAUDE_CONFIG_DIR` if set, else `~/.claude`) and present it in an easy-to-scan format.

For each conversation, show:
- Entry number
- Date/time (human readable format: "Nov 10, 2025 15:48")
- Project name (just the folder name, not full path)
- First 60-80 characters of the conversation topic
- Session ID (if available)

Format each table as plain text with padded columns, not as a Markdown table.

Focus on the most recent 10 conversations in the first table. If there are more, show another 5-7 in an "Additional Recent Conversations" table.

At the end, include:
---
💡 Tip: Resume any conversation by running:
- claude --resume <session-id> to resume that session
- claude --resume to see an interactive list of recent sessions
