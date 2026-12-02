# Studio MCP

HTTP MCP server for Rocketbox Studio content tools, mounted in Rails at `/mcp`.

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

List/get payloads always include `vertical` (slug) so the client can see which market it is on. Studio HTML URLs are `/studio/:vertical/...`.

## Tools

`list_verticals` / `get_vertical` / `set_vertical`, guide chapters / rules / rule examples (CRUD), media bank (CRUD + tags), Studio posts (CRUD), post scenes (list/get), `attach_post_frame`, `list_presets`, `list_guides` / `get_guide`.

Image inputs accept an `https` URL or a `data:` URI.

## Key files

- Mount: [`config/routes.rb`](/config/routes.rb)
- Verticals: [`app/models/vertical.rb`](/app/models/vertical.rb), [`app/services/mcp_tools/verticals.rb`](/app/services/mcp_tools/verticals.rb)
- OAuth helpers: [`lib/mcp_auth.rb`](/lib/mcp_auth.rb), [`lib/mcp_token_verifier.rb`](/lib/mcp_token_verifier.rb)
- Tools: [`app/services/mcp_tools/`](/app/services/mcp_tools/)
- Consent UI: [`app/controllers/mcp/oauth/authorizations_controller.rb`](/app/controllers/mcp/oauth/authorizations_controller.rb)
