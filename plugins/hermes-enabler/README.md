# HermesEnabler agent plugin

Four skills, shared by agent-agnostic, Claude Code, and Codex plugin manifests, for working on HermesEnabler 2: building, signing and installing, troubleshooting, and contributing. There is no MCP server.

Primary marketplace entry: [`.agents/plugins/marketplace.json`](../../.agents/plugins/marketplace.json).

Claude Code (optional):

```sh
claude plugin marketplace add <owner>/HermesEnabler
claude plugin install hermes-enabler@hermes-enabler
```

Codex (optional): add this repository as a marketplace and enable `hermes-enabler@hermes-enabler`.
