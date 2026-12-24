# Security

netryx runs as root on the router, reads what the house's devices connect to, and writes firewall
rules. Please report a flaw privately.

## Reporting a vulnerability

Use GitHub's private report:
[Report a vulnerability](https://github.com/TAIPANBOX/netryx/security/advisories/new).
Do not open a public issue or pull request for it.

Please include:

- what you did and what happened, with the commands, so it can be reproduced;
- the router's architecture (`cat /etc/apk/arch`) and OpenWrt version (`cat /etc/openwrt_release`);
- the package version (`apk list --installed | grep netryx`) or the commit you built. Leave out real
  device names, addresses and tokens.

Supported: `main`. A fix lands there, and the advisory is published once the fix is in.

## In scope

- the console: a view or a change without a LuCI session, a change without its CSRF token, a one-time
  code used twice or by another session, a request answered under a host name that is not the
  router's;
- the page: a device's name, or anything else a device controls, reaching the page as markup;
- the rules: a refused ruleset that opens what was blocked, a rule that disappears at a stop or a
  boot, a device that gets out of quarantine;
- the agent's side: anything the ubus object `netryx` or an `agent_*` section can change beyond the
  agent's own rules;
- secrets: the Telegram token or a session reaching a log, an error or the page.

## Not a vulnerability here

The README lists the [limits by design](README.md#limits-by-design): what the router cannot see, such
as a device behind a second router, is described there. A way past a block that the list does not
describe is worth reporting.

A flaw in OpenWrt, nftables, LuCI or Go itself belongs upstream.
