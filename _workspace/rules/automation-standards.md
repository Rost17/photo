# Code & Automation Standards

## API Integration Rules
- **MANDATORY**: Before any API integration, read the relevant doc from `_workspace/knowledge-base/api-docs/`. See [API Docs Index](_workspace/knowledge-base/api-docs/README.md).
- Always use environment variables for API keys — NEVER hardcode
- Store `.env.example` with placeholder values in each client directory
- Test API calls with minimal payloads before full implementation
- **GHL API HARD RULE** *(promoted 2026-03-30)*: Before ANY GHL API call: (1) timestamps = epoch milliseconds, (2) Universal module raw URLs require explicit `locationId`, (3) version headers mandatory.

## Make.com / Automation Workflows
- Document every scenario: trigger, steps, expected output
- Always include error handling paths
- Name scenarios: `[Client] - [Purpose] - [Version]`
- **Filter value verification** *(promoted 2026-03-30)*: Verify filter/router conditions match exact CRM field values — underscores vs spaces, case sensitivity, trailing whitespace.
- **Module ID remapping**: Two-pass replacement: direct refs `{{ID.field}}` AND refs inside functions like `if(ID.field)`.
- **Function verification** *(promoted 2026-04-01)*: Make.com does NOT have `multiply()`, `subtract()`. Use operators directly (`*`, `-`, `+`).
- **Blueprint import checklist** *(promoted 2026-04-01)*: After EVERY import, verify in UI: (1) ALL router filters present, (2) webhook has correct webhook selected, (3) all connections intact.

## AI Setter / Prompt Engineering
- Version all prompts (v1, v2, etc.) — never delete old versions
- Test against edge cases before deploying
- Document the "why" behind prompt design decisions

## Browser Automation (Playwright MCP)
- Playwright MCP server in `.mcp.json` opens real Chromium browser
- Per-client browser configs at `_workspace/browser-configs/<client>.json`
- Never display passwords in output
- Credentials reference env vars in `.env.local` (gitignored)
- Always take screenshots after significant actions
- Generate session report at end of every `/live-test` session
