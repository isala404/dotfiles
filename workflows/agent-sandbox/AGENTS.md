Call `memory_init` from the `memory` MCP server at the start of every session before doing anything else.
All personal instructions, memories, skills, and project journals live on Memory MCP (`projects/<slug>/NOTES.txt`); keep local scratch in `~/.agent-workspace/<slug>/tmp/` or this directory's task `tmp/`.
Precedence: user's direct message > repo `AGENTS.md` > `memory_init`.
