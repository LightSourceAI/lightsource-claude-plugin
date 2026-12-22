---
name: graphql-request
description: Executes a GraphQL query or mutation against the LightSource API. Handles endpoint selection and authentication. All other skills should delegate API calls through this skill.
---

## Goal

Send a GraphQL request to the LightSource API and return the response.

## Execution

A LightSource MCP server makes the request for you. In the Claude desktop app the
LightSource desktop extension runs it; in Claude Code the plugin runs it. Call
its `graphql_request` tool with the operation and its variables:

```
graphql_request
  query:     "query WhoAmI { session { currentUser { display } } }"
  variables: { "id": "abc123" }     # omit for operations with no variables
```

Its full name depends on where the server comes from, so use whatever the tool
list actually shows. If no LightSource tools are listed:

- In the Claude desktop app (Cowork or chat), the LightSource desktop extension
  is not installed or is turned off. Tell the user to install it, or turn it on
  under Settings → Extensions, and stop.
- In Claude Code, the plugin's server did not start, which usually means Node.js
  18 or newer is missing. Tell the user, and stop.

The server runs as a normal process on the user's machine, so it reaches
`api.lightsource.ai` directly. That is what makes this work in Cowork, where the
Bash tool runs in a sandbox with no egress to the API.

Two rules that still matter:

Pass user-supplied text through `variables` rather than interpolating it into
`query`, so quotes, newlines, and pasted content cannot corrupt the operation.

Never read, print, or ask for the API key. The server resolves it internally and
redacts it from its own output; nothing else should touch it.

The server also exposes `upload_file` (see below) and `credential_status`, which
reports whether a key was found and where it came from without revealing it or
calling the API — useful when authentication is failing and you want to separate
"no key" from "key rejected".

## Reading the result

On success the tool returns the raw JSON response; use the `data` payload.

On failure it returns an error result whose text names the cause, already
classified. You do not need to re-derive any of this:

| What the tool says                             | Meaning                                                                                                          | What to do                                                                                                                  |
| ---------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- |
| `No API key found` / `No usable API key found` | Nothing to authenticate with; no request was made                                                                | Relay the setup instructions in the tool output. Never ask the user to paste a key into the conversation                    |
| `The stored LightSource API key was rejected`  | A key was found but the API refused it, whether by HTTP 401/403, a null `session`, or an `UNAUTHENTICATED` error | Say the stored key was rejected rather than missing — it was probably revoked or rotated — and relay the setup instructions |
| `GraphQL reported errors`                      | The request reached the API and failed on its own terms, usually a schema or input problem                       | Report the errors. Do not proceed as if the call worked, and do not blame the credentials                                   |
| `The API returned HTTP <code>`                 | Server-side or gateway failure                                                                                   | Report it; retry if it looks transient                                                                                      |
| `Could not reach ...` / `timed out`            | The host process could not complete the connection                                                               | Report it. Check the user's network and any corporate proxy. This is about the user's machine, not the sandbox              |

To confirm the stored key works before running a real workflow, call
`graphql_request` with this operation and no variables — it exercises credential
resolution end to end:

```graphql
query CredentialCheck {
  session {
    currentUser {
      display
      emailAddress
    }
    currentTeam {
      displayName
      namespace
    }
  }
}
```

## Authentication

The MCP server holds the API key, and no skill should read, restate, or work
around it:

- In the desktop app, the user enters the key in the extension's settings, and
  the app keeps it in the OS keychain.
- In Claude Code, the user enters it under `/plugin` → lightsource → Configure
  options, which also uses the keychain. If that is empty, the server reads
  `~/.config/lightsource/credentials.json` instead.

`credential_status` reports whether the server found a key and where it came
from, without revealing it or calling the API.

When the key is missing or rejected, the tool output says where to enter a new
one — relay it. Never ask for a key in the conversation, and never accept one
typed there.

Keys come from **Settings → API Keys** in the LightSource app.

## How to use from another skill

Instead of hardcoding a request, describe the GraphQL operation needed and note:
Instead of hardcoding a request, describe the GraphQL operation needed and note:

> "Execute this via the graphql-request skill."

## Common lookups

### Resolve an RFQ name → ID

Used by any skill that accepts an RFQ name or ID. If given a name, run this first and use the returned `id` for all subsequent calls. Pick the closest match by title if multiple results are returned; confirm with the user if ambiguous.

```graphql
{
  sourcingProjectSearch(query: "<name>", first: 5) {
    edges {
      node {
        id
        latestRevision {
          title
        }
      }
    }
  }
}
```

## File upload procedure

Used whenever a file must be uploaded to LightSource before being attached to an
item, ingestion batch, or sync transaction.

Call the `upload_file` tool with a path on the user's machine. It runs the whole
prepare → PUT → finalize sequence and returns the `userFileId` that other
mutations reference:

```
upload_file
  path:        "/Users/you/Downloads/parts.csv"
  fileName:    "Q3 parts"            # optional, defaults to the file's basename
  mimeType:    "text/csv"            # optional, inferred from the extension
  accessLevel: "PRIVATE"             # PRIVATE | PUBLIC_LIGHTSOURCE | PUBLIC_INTERNET
```

`accessLevel` defaults to `PRIVATE` (team-only); `PUBLIC_LIGHTSOURCE` is visible
to connected teams. The tool fails loudly rather than returning an id if the
upload does not finalize as `COMPLETE`.

Pass a host path, not a sandbox path. Files the user attaches to a Cowork
conversation are visible to the Bash tool under `/sessions/.../mnt/uploads`, but
the MCP server runs outside that sandbox and cannot see those paths; it needs the
location on the user's own filesystem.

### Doing it by hand

Only relevant when using the Bash fallback above. Three steps: `userFilePrepareUpload`
with the `mimeType` returns an `uploadUrl` and `pendingUpload.id`; a plain `PUT`
of the file bytes to that URL follows, with a `Content-Type` header and no
`Authorization` header, since the signature is in the URL and a bearer token can
invalidate it; then `userFileFinalizeUpload` with the `fileId`, `fileName`, and
`accessLevel` returns `pendingUpload.status` and `userFile.id`. Store the URL in
a shell variable as soon as step 1 returns it and reference the variable —
copy-pasting mangles the special characters in the signature. If `status` is not
`COMPLETE`, report the error and stop.

```graphql
mutation Prepare($input: UserFilePrepareUploadInput!) {
  userFilePrepareUpload(input: $input) {
    uploadUrl
    pendingUpload {
      id
    }
  }
}

mutation Finalize($input: UserFileFinalizeUploadInput!) {
  userFileFinalizeUpload(input: $input) {
    pendingUpload {
      status
      userFile {
        id
      }
    }
  }
}
```
