# LightSource for Claude

Run your sourcing workflows from Claude: create RFQs, add parts from a spreadsheet you drop into the chat, assign suppliers, run AI award optimization, and keep your parts and supplier records up to date.

It works in the Claude desktop app (Cowork and chat) and in Claude Code. It does not work on claude.ai on the web or in the mobile apps.

## What you install

- **The `lightsource` plugin** contains the skills: the step-by-step instructions Claude follows for each workflow.
- **A small server that connects to your LightSource account.** It holds your API key and makes the API calls, so Claude never sees the key.
  - In the desktop app, the server comes as the **LightSource extension**, a file you install once. The app runs it with its own built-in Node.js.
  - In Claude Code, the plugin runs the server itself, using Node.js 18 or newer on your computer.

You need a LightSource API key from **Settings → API Keys** in the LightSource app.

## Claude desktop app (Cowork)

No terminal and no Node.js install needed. Works on macOS and Windows.

1. **Install the extension.** Download [lightsource.mcpb](https://github.com/LightSourceAI/lightsource-claude-plugin/releases/latest/download/lightsource.mcpb) and double-click it, or drag it onto the Claude window. Click **Install**.

   <img src="docs/images/desktop-1-install-extension.png" alt="The LightSource extension's install window, with the Install button marked" width="600">

   When Claude asks for the **LightSource API key**, paste your key and click **Save**.

   <img src="docs/images/desktop-2-enter-api-key.png" alt="The Configure LightSource window, with the API key field and the Save button marked" width="600">

   Make sure the extension is turned on. It then appears under **Your plugins** as **LightSource, Desktop extension**.

   <img src="docs/images/desktop-3-extension-enabled.png" alt="The Your plugins page, with the LightSource desktop extension marked" width="600">

2. **Add the LightSource marketplace.** In the Claude desktop app, open **Customize → Plugins**, choose **Add marketplace**, and enter `https://github.com/LightSourceAI/lightsource-claude-plugin`. Do this in your own settings, not under Organization settings.
3. **Install the plugin.** In the marketplace, install **lightsource**.
4. **Check that it works.** In a new Cowork conversation, send `/lightsource:whoami`. It shows your LightSource user and team.

To change your API key later, open the desktop app's settings, go to **Extensions**, select **LightSource**, and enter the new key.

The plugin's page lists a local MCP server that Cowork doesn't start. That's expected: in the desktop app, the extension provides the connection instead.

### Rolling it out to a whole organization

An organization owner can make both parts available to every member:

- Upload `lightsource.mcpb` under **Organization settings → Extensions**.
- Upload the plugin as a zip of this repository under **Organization settings → Plugins**.

Each member still enters their own API key when they install the extension.

## Claude Code

Needs Node.js 18 or newer (`node --version`).

```
/plugin marketplace add https://github.com/LightSourceAI/lightsource-claude-plugin
/plugin install lightsource@lightsource-claude
```

Then run `/plugin`, and on the **Installed** tab select **lightsource**.

<img src="docs/images/claude-code-1-plugin-list.png" alt="The Installed tab of /plugin, with the lightsource plugin marked" width="600">

Choose **Configure options**.

<img src="docs/images/claude-code-2-configure-options.png" alt="The lightsource plugin's page, with Configure options marked" width="600">

Select **LightSource API key**, paste your key, and choose **Save**. The key is stored in your OS keychain.

<img src="docs/images/claude-code-3-enter-api-key.png" alt="The Configure lightsource screen, with the API key field and Save marked" width="600">

Run `/reload-plugins` and send `/lightsource:whoami` to check.

Instead of the plugin option, you can set `LIGHTSOURCE_API_KEY` in the environment, or put `{"api_key": "..."}` in `~/.config/lightsource/credentials.json`. The server checks the environment and plugin option first, then the file.

## Using it

Describe the outcome you want and attach files by dragging them into the prompt box. Claude picks the right skill and asks for anything it's missing. To invoke a skill directly, type `/` and pick it from the list.

> "Launch an RFQ called _Q3 Machined Housings_ from this spreadsheet, assign suppliers, and add Dana as a collaborator."

> "Pull the parts out of these three supplier PDFs and add them to the _Q3 Machined Housings_ RFQ."

> "Run award optimization on _Q3 Machined Housings_ and tell me what it picked."

## Skills

Claude selects these automatically, or you can invoke one as `/lightsource:<skill-name>`.

| Skill                                   | Description                                                                                                                  |
| --------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| `/lightsource:launch-rfq`               | Full pipeline: create an RFQ, add parts from a file, assign suppliers, add a collaborator, and post an internal team message |
| `/lightsource:add-items-to-rfq`         | Add parts to an existing RFQ from a file or by part name/number                                                              |
| `/lightsource:add-items-ai-ingestion`   | Use the AI ingestion pipeline to extract and add parts from one or more files                                                |
| `/lightsource:assign-suppliers-to-rfq`  | Assign relevant suppliers to an RFQ based on part categories                                                                 |
| `/lightsource:optimize-rfq-award`       | Trigger AI award optimization, poll until ready, then approve to create an award scenario                                    |
| `/lightsource:add-internal-rfq-message` | Post a message to the internal (team-only) thread of an RFQ                                                                  |
| `/lightsource:add-rfq-collaborator`     | Add one or more team members as collaborators on an RFQ                                                                      |
| `/lightsource:manage-items`             | Search, update, archive, delete, and attach files to individual parts                                                        |
| `/lightsource:manage-suppliers`         | Query, update, and manage supplier companies and contacts in your rolodex                                                    |
| `/lightsource:whoami`                   | Show the LightSource user and team tied to your API key                                                                      |
| `/lightsource:graphql-request`          | Execute a GraphQL query or mutation directly against the LightSource API                                                     |

## Limitations

- **Desktop app and Claude Code only.** Claude on the web and on mobile can't run the server. Messages sent from the mobile app through Dispatch still work, because they run on your desktop.
- **Extension updates.** The extension doesn't update itself. When we release a new version, download and install `lightsource.mcpb` again. The plugin's skills update through the marketplace.
- **Organization policies.** If your organization restricts extensions, an owner needs to upload the extension for you (see above).
- **Network access.** Requests go from your computer to `https://api.lightsource.ai`. Anything that blocks the LightSource web app in your browser, such as a corporate proxy or firewall, blocks these too, plus the storage host that file uploads go to.
- **Sending an RFQ to suppliers** is deliberately out of scope. The skills create and fill in RFQs, and sending them stays a human step in the LightSource app.

## Developing

```bash
node mcp-server/test.js          # tests against a stub API, no network needed
./scripts/build-mcpb.sh          # builds dist/lightsource.mcpb
LIGHTSOURCE_MCP_DEBUG=1 ...      # log protocol traffic to stderr
LIGHTSOURCE_API_ENDPOINT=...     # point at a staging API
```

Pushing a tag like `v1.0.0` runs the tests and publishes `lightsource.mcpb` as a GitHub release. The tag must match the versions in `.claude-plugin/plugin.json` and `extension/manifest.json`.

## Support

Questions or issues? Contact [support@lightsource.ai](mailto:support@lightsource.ai).
