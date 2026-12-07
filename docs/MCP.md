# Studio MCP

HTTP MCP server for Rocketbox Studio content tools (plus production `run_ruby`), mounted in Rails at `/mcp`.

## Connect

Production endpoint:

```text
https://rocketbox.plus/mcp
```

In Cursor (or any MCP host with OAuth): add an MCP server with that URL (Streamable HTTP). The host discovers OAuth from the `401` `WWW-Authenticate` challenge, opens a browser to authorize as a **Rocketbox admin**, then calls tools with a bearer token.

Locally: `http://localhost:3003/mcp` (or set `MCP_BASE_URL` when using the tunnel, e.g. `https://dev.rocketbox.plus`).

## Auth

- Resource: `/mcp` (OAuth 2.1 resource server via the official [`mcp`](https://rubygems.org/gems/mcp) gem)
- Authorization server: same app (`/.well-known/oauth-authorization-server`, `/oauth/authorize`, `/oauth/token`, `/oauth/register`)
- Scope: `mcp:studio`
- Only **admin** users can approve consent; tokens are rejected otherwise

## Verticals

Studio content is scoped by **vertical** (code constants in [`Vertical`](/app/models/vertical.rb)):

| Slug | Name |
|------|------|
| `barbershops` | Barbershops |
| `language-schools` | Language schools |

MCP clients usually stay on one vertical for a day or two:

1. `list_verticals` — see options and the current session vertical
2. `set_vertical` with `slug` — stores the session vertical on the admin user
3. Call the rest of the tools — they use that vertical automatically
4. Optional `vertical=` on a call overrides the session for that call only
5. `get_vertical` — read the session vertical (or pass `slug` to inspect one)

List/get payloads always include `vertical` (slug) so the client can see which market it is on. Studio HTML URLs are `/internal/...?vertical=...`.

## Tools

`list_verticals` / `get_vertical` / `set_vertical`, guide chapters / rules / rule examples (CRUD), media bank (CRUD + tags), Studio posts (CRUD), post scenes (list/get), `attach_post_frame`, `list_presets`, `list_guides` / `get_guide`, and `run_ruby`.

Image inputs accept an `https` URL or a `data:` URI.

A guide rule has at most one PDF checklist ([`GuideRule#pdf`](/app/models/guide_rule.rb)). `create_guide_rule` and `update_guide_rule` take `pdf` (`https` URL or `data:application/pdf;base64,…`) and optional `pdf_filename` (the public download label, without relying on the extension). `update_guide_rule` with `purge_pdf: true` detaches it; a `pdf` passed in the same call replaces the file instead. List and get payloads include `pdf_url` and `pdf_filename` (`null` when none). 15 MB max. The chapter page links the file under the rule body.

### `run_ruby` (production eval)

Rails-runner style eval in the **live app process / production DB**, same trust as `bin/kamal app exec --reuse "bin/rails runner '…'"`.

| | |
|--|--|
| Param | `code` (required Ruby string) |
| Returns | `stdout`, `stderr`, last expression `result` (inspect), `status`, `duration_ms` |
| Limits | ~30s hard timeout; stdout/stderr/result truncated around 64KB each |
| Safety | **No dry-run, no rollback sandbox.** Side effects persist. |
| Auth | Admin OAuth (`mcp:studio`), same as other MCP tools |
| Audit | Append-only [`McpRubyRun`](/app/models/mcp_ruby_run.rb) rows (user, code, status, error, output byte lengths + digest, duration). Browse in ActiveAdmin → MCP Ruby runs. Failed and timed-out runs are logged too. |

Example call arguments: `{ "code": "User.admin.count" }`.

## Key files

- Mount: [`config/routes.rb`](/config/routes.rb)
- Verticals: [`app/models/vertical.rb`](/app/models/vertical.rb), [`app/services/mcp_tools/verticals.rb`](/app/services/mcp_tools/verticals.rb)
- OAuth helpers: [`lib/mcp_auth.rb`](/lib/mcp_auth.rb), [`lib/mcp_token_verifier.rb`](/lib/mcp_token_verifier.rb)
- Tools: [`app/services/mcp_tools/`](/app/services/mcp_tools/) (incl. [`run_ruby.rb`](/app/services/mcp_tools/run_ruby.rb))
- Consent UI: [`app/controllers/mcp/oauth/authorizations_controller.rb`](/app/controllers/mcp/oauth/authorizations_controller.rb)
