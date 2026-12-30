<div align="center">

![netryx: the home network console that runs on the OpenWrt router itself](docs/banner.svg)

# netryx

A home network console that runs **on** the OpenWrt router, not beside it: which device went
where, what each app is, and what to do about it. Rules, time limits, quarantine for new devices
and alerts, with no cloud and no telemetry.

![OpenWrt 25.12](https://img.shields.io/badge/OpenWrt-25.12-2dd4bf)
![Go 1.27](https://img.shields.io/badge/Go-1.27-4493f8)
![no cloud](https://img.shields.io/badge/cloud-none-3fb950)
[![license MIT](https://img.shields.io/badge/license-MIT-9aa7b8)](LICENSE)

</div>

![The overview: the line, the house's traffic by client over 24 hours, the top clients, apps and the countries the traffic went to](docs/images/overview.png)

<sub>Every screenshot here is the real console on an OpenWrt 25.12 router in a lab, with a
synthetic house: five devices in network namespaces with the habits of a TV, a laptop, a phone, a
camera and a game console, on the real internet. The names, addresses and MACs are made up.</sub>

## What it does

- **Who is on the network, and what they do.** Every device by its hardware address, with its
  name, vendor, address, how it is connected, and its traffic by app, by country and by network,
  live and over an hour, a day, a week or a month.
- **How the router is wired.** Its networks, the ports and who is plugged into each, Wi-Fi
  radios and clients with their signal, WireGuard peers and port forwards, read only.
- **The whole house at a glance.** Every app the house used and every country, network and domain
  it reached, with the clients behind each and the rules that close it.
- **Find and see anything in place.** Every name is a link to its own view, and the chips at
  the top say how you got there and what it belongs to. Resting the mouse on a name shows a short
  card. Cmd+K, Ctrl+K or `/` finds any device, app, country, network, domain, group or rule by
  name, address, MAC or AS number. Each row in Clients and Apps draws its last hour, and two or
  three devices can be compared side by side.
- **Charts you can read with the mouse.** Pointing at a traffic chart says what each device or
  app moved at that moment, and every chart on the screen marks the same moment. Dragging across
  a stretch shows the whole screen for that stretch, and Back returns to the full period. The
  legend hides a layer or shows it alone, alerts sit on the time axis where they happened, and
  "What made this spike?" opens the busiest moment. With a stretch picked and the right to change
  things, "Ask the router's agent" puts a question about it to
  [Hermes](https://github.com/TAIPANBOX/hermes-openwrt) on the same router, with a short summary
  the router computes (the busiest clients, apps, countries and connections); the answer says a
  model wrote it, what it cost and what is left of the hour's questions and the day's budget. It
  needs Hermes's question API turned on (`hermes.api.enabled`); otherwise the chart says the
  agent is not enabled on this router.
- **Apps, not ports.** A connection is named by the name the device asked for: the TLS handshake,
  QUIC, and the router's own resolver when the handshake hides it. About 260 apps (TikTok,
  YouTube, Netflix, Steam, WhatsApp...) are told apart, each with its icon.
- **Rules.** Block an app, a category, a country or the whole internet, for one device or a
  group, at certain hours and days, or until a time. A **time limit** gives an app so many
  minutes a day and blocks it until midnight once they are used. "30 more minutes" is one tap.
- **New devices wait outside.** With quarantine on, a device the router has never seen gets the
  internet and nothing of the house until you approve it. A camera or a TV can be **isolated**
  from the rest of the house for good.
- **Alerts.** A new device, a try to reach a blocked country, an unusual upload: in the console,
  and through a Telegram bot if you have one.
- **DNS filters.** Force the house's DNS through the router, block DNS over TLS and HTTPS, safe
  search for a group, and switch adblock-fast lists.
- **For your monitoring.** `/metrics` in the Prometheus format, `/api/snapshot` as JSON, and
  Zabbix low-level discovery.
- **For a router agent.** [Hermes](https://github.com/TAIPANBOX/hermes-openwrt) reads netryx over a
  read-only ubus object and writes rules as UCI sections under a rollback
  ([docs/agent.md](docs/agent.md)).

| | |
|---|---|
| ![A device's full view: who it is and where it is connected, a map of where its connections go, what it does now, its history, and the rules and limits on it](docs/images/client.png) | ![The rules: a daily TikTok limit for the Kids group, a bedtime for the game console, and two countries blocked for the camera](docs/images/rules.png) |
| **A device**, its full view: where it is connected and where its connections go | **Rules**, a time limit, a bedtime and a country block |
| ![Quarantine: a new smart plug waiting for approval, and two alerts, a new device and a camera that tried to reach a blocked country](docs/images/security.png) | ![The live connection table filtered to one phone, with the details of one flow: its app, country, network and bytes](docs/images/flows.png) |
| **Security**, a newcomer in quarantine and the alerts | **Flows**, every live connection, searchable |
| ![Every app the house used over 24 hours: its category, the clients that used it, its share of the house and its traffic, and the rules that limit it](docs/images/apps.png) | ![Every country the house reached over 24 hours with the clients that went there, its share and a block button, and the networks and domains behind them](docs/images/destinations.png) |
| **Apps**, the whole house by app, with who used each | **Destinations**, countries, networks and domains, and who went there |

![The router's wiring: its networks with addresses and traffic, the ports with the device behind each, a router without Wi-Fi saying so, WireGuard peers with their last handshake, and two port forwards](docs/images/network.png)

![Every device: its address, MAC, connection, group, traffic now, over the last hour and over 24 hours, its top app and how many countries it talked to](docs/images/clients.png)

## How it sees traffic without copying it

netryx copies **only the start of a connection, and only when it can be named.** The selection is
by what a packet is, not by whether its flow is new: a TLS record that opens a ClientHello, or a
QUIC long header on udp/443. That packet opens a budget of three packets for its flow, sized to a
ClientHello with post-quantum key shares, and then nothing more is copied.

On a Flint 2 (MT7986, OpenWrt 25.12.5), 20 MB of ordinary traffic plus three TLS handshakes
crossed the bridge: 6507 packets and 21.43 MB seen, **9 packets and 2388 bytes copied**, 0.011% of
the bytes. The counters are in the nftables rule itself, so you can read them on your own router:

```
nft list chain netdev netryx observe
```

It hangs on the **ingress hook of the bridge's member ports**. With flow offloading on, an
established flow stops passing the forward hook and a monitor there goes blind; at ingress the
handshake is seen first, with the device's own hardware address and an address not yet through
NAT. A port that disappears, as every `wifi reload` does, is noticed and attached again.

Bytes come from conntrack, counted once: a dump that races a destroy, a flow first met in a dump
and a reused key are each counted exactly once, and what a full table pushes out is reported as
lost rather than guessed.

**Encrypted Client Hello** hides the name in the handshake, so netryx also reads the router's own
resolver: the questions devices ask and the answers it gives, believed only from the router
itself. Each name in the console says how it was learned. That is the most personal part, and it
is one setting: `uci set netryx.main.passive_dns='0'`.

## Measured

On real routers and a lab, each figure with the command that produced it in
[docs/flint2-measured.md](docs/flint2-measured.md) and the `docs/*-measured.md` files.

| | |
|---|---|
| Copied of what crossed the bridge | 9 packets and 2388 bytes of 21.43 MB (0.011%) |
| Rules enforced on a Flint 2 | with flow offloading off, the software flowtable and the hardware flowtable setting, Wi-Fi clients, one reboot |
| Console bytes against the line's own counters | within -0.14% to -1.78% |
| Memory on a Flint 2 (1 GB) | 133 to 135 MB under load; the heaviest apply, every country blocked at once, peaks at 158 MB with the default `memory_limit` of 160 MiB (242 MB without it) |
| Every country blocked | 296 384 set elements, 44 MB of kernel memory |
| A 512 MB router (Beryl AX) | idle 48 MB; a typical household's rules peak netryx at 70 MB with 223 MB left; ten countries fit with 81 MB left; every country does not fit, and an apply that would not fit is refused before nft runs, with the reason ([docs/small-router-memory-measured.md](docs/small-router-memory-measured.md)) |
| The memory limit | follows the router's RAM unless the config names one: 128 MiB up to 768 MiB, 160 MiB above |
| Flash written | about 3.4 MB a day for a profile of 30 busy devices: one file per closed hour and per closed day |

## Install

OpenWrt 25.12 with `apk`, from the signed feed. On the router, as root:

```sh
wget -O /etc/apk/keys/netryx.pem https://taipanbox.github.io/netryx/netryx.pem
sha256sum /etc/apk/keys/netryx.pem
# 7ecf4dcfa7d498b3ee5c5a23235c6829c6b0a2beee039b835978eea832c5fdd6
echo "https://taipanbox.github.io/netryx/25.12/$(cat /etc/apk/arch)/packages.adb" \
    >> /etc/apk/repositories.d/customfeeds.list
apk update
apk add netryx
netryx check                                # asks the kernel whether this router can run it
/etc/init.d/netryx start
```

Stop if the sum differs. The package is about 11 MB to download and 28 MB on the router, and pulls in
the kernel modules it needs (`kmod-nf-conntrack-netlink`, `kmod-nfnetlink-log`, `kmod-nft-bridge`) and
`nftables`. The feed has `aarch64_cortex-a53` (GL.iNet Flint 2, Beryl AX and other Filogic routers),
`aarch64_generic`, `arm_cortex-a7_neon-vfpv4` and `x86_64`; [docs/feed.md](docs/feed.md) says how it is
signed and checked.

`netryx check` dry-runs the exact ruleset through the kernel without touching the running
firewall, reports the flow-offloading setting, and names what is missing by its cause.

### Opening the console

The console signs you in with your LuCI account; there is no password of its own. Three ways in:

- **From LuCI.** Network → Network console opens it signed in, with no second login. The LuCI
  page asks the router for a one-time code (128 bits, good for 30 seconds and one use, bound to
  your LuCI session, your user name and a random value the page leaves in your browser's cookie),
  and the console exchanges it for a session of its own. A link with a code opens nothing in
  anyone else's browser. The
  code travels in the address fragment, which the browser never sends to a server, and the console
  takes it out of the address and the history at once. Leaving the console does not sign you out
  of LuCI. A console nobody uses (no mouse, key or focus on the page) for LuCI's session time,
  an hour by default, signs itself out, as LuCI does: an open tab polling the router does not
  keep it alive. This needs the console on a house-side address (below).
- **Over HTTPS on the house network.** Set `netryx.main.listen` to the router's LAN address, for
  example `192.168.1.1:8788`, and restart netryx. `0.0.0.0:8788` also works and keeps the SSH
  tunnel on loopback, but it takes in the WAN address too: netryx then refuses every request that
  arrives on an address outside the house (421) and says so in the log, so the LAN address is the
  better choice. The console then speaks https, with uhttpd's certificate
  when the router has one (`/etc/uhttpd.crt`, the one LuCI over https uses) and otherwise a
  self-signed certificate of its own, made once and kept in `/etc/netryx/console.crt` (ECDSA
  P-256, the key readable by root only). The console accepts TLS 1.3 only (every current browser
  speaks it), which keeps the hybrid post-quantum key exchange X25519MLKEM768 that Go offers by
  default from being talked down to a classical one. Plain http to the same port is sent to https
  (`option http_redirect '0'` refuses it instead). No HSTS is sent: the console is usually
  reached by IP address.
- **Through an SSH tunnel.** By default the console listens on `127.0.0.1:8788` only:
  `ssh -L 8788:127.0.0.1:8788 root@192.168.1.1`, then <http://127.0.0.1:8788/>. From the router
  itself the console stays plain http, so the tunnel works whatever `listen` says.

**Accepting the self-signed certificate.** The first time, the browser warns that the certificate
is not trusted, because the router made it itself. Open `https://<router>:8788/` once, check the
address is your router's, and accept it (Chrome and Edge: Advanced, then Proceed; Firefox: Advanced,
then Accept the Risk; Safari: Show Details, then visit this website). The browser remembers it, and
the certificate stays the same across restarts and upgrades. Then open the console from LuCI again:
a code is good for 30 seconds, which a first warning page can outlast.

Everything else is in `/etc/config/netryx`, each option explained where it stands.

A login other than root needs the netryx grant in `/etc/config/rpcd`, written as `list` lines:

```
config login
	option username 'family'
	option password '$p$family'
	list read 'netryx'
	list write 'netryx'
```

`list read` lets the login see the console, `list write` lets it change rules; add
`list read 'luci-app-netryx'` for LuCI's Network console entry. Written as
`option read 'netryx'`, rpcd does not take it as a grant, and the console answers that this user
has no access to netryx.

Going back to an older netryx is not supported: an older binary reads a session that came from
LuCI as one of its own, and its logout would then end the LuCI session too. Sign out of the
console before downgrading.

### Building it yourself

For another architecture, or to change the code (Go 1.27, Node for the console page, Docker for
`apk mkpkg`):

```sh
sh scripts/fetch-data.sh data               # address table, vendor list, v2fly lists, Simple Icons
go run ./tools/appmap -v2fly data/v2fly/data -catalog tools/appmap/catalog.tsv \
    -o data/appmap.tsv -meta data/apps-meta.json
go run ./tools/iconpack -si data/simple-icons/icons -meta data/apps-meta.json \
    -out internal/web/dist/icons
sh package/netryx/mkapk.sh aarch64_cortex-a53   # the console page, the binary, the package
```

Copy the package to the router and `apk add --allow-untrusted netryx-0.1.0-r1.apk`: a package you
built carries no signature. `arm_cortex-a9` and `mips` build from the same script (`build.sh` maps
the OpenWrt name to Go's).

## Security

- **The page fetches nothing from outside the router.** A strict Content-Security-Policy allows
  only the router itself, brand icons are built into the binary or fetched once by the router
  from the brand's own site, and a device's own name cannot bring markup onto the page.
- **Every view needs a LuCI session**, every change also its CSRF token, and the cookie is an
  opaque handle, never the rpcd session. Logins are rate limited. A code from LuCI's page is good
  once, for 30 seconds, for the session that asked for it; only its hash is kept, in RAM, and it is
  never logged. The ubus object that mints it, `luci.netryx`, is apart from `netryx`, so an
  agent's grant for `netryx.*` cannot reach it.
- **Only the router's own names reach it.** A request with any other Host header (a rebound DNS
  name, the WAN address) gets 421.
- **Rules outlive the process and fail closed.** The ruleset is one nftables table applied in one
  transaction, kept when netryx stops and loaded again at boot; a ruleset the kernel refuses leaves
  the previous one in force, and a missing data file never opens what was blocked.
- **The agent reads, and changes only its own.** The ubus object `netryx` has six methods, all
  reads; an agent's rule is a UCI section named `agent_*` under openwrt-mcp's rollback, and it
  cannot touch the owner's rules, the DNS filters, the quarantine or the alerts.
- **The Telegram token** is read from Hermes's root-only file only when sending, refused if anyone
  else can read it, and never written to a log or an error.

## Limits by design

- Ingress on the LAN ports sees the house-to-internet direction, so a knock arriving from the
  internet is not in this picture.
- QUIC Initial packets are named by the resolver, not decrypted.
- Once hardware offload has programmed a flow, its packets never reach the CPU. The handshake has
  passed by then; a late one, such as STARTTLS, is not seen.
- A device behind a second router or a 3-address repeater arrives as one MAC.
- A Wi-Fi device is isolated from its SSID neighbours only when the SSID isolates clients itself;
  the console says so on the device.
- On a 512 MB router not every country can be blocked at once: the router holds about ten.
  A rule set that would not fit is refused with the reason, and what is in force stays in force.

## How it is tested

Every test is run against the broken code first and must fail there. Every gate in `scripts/` has
a case in `scripts/gates-have-teeth.sh` that plants its own fault and requires the failure, and the
scenarios in `features/` are bound both ways to named tests by `scripts/scenarios-bound.sh`. The
invariants are listed in [CLAUDE.md](CLAUDE.md); [docs/promises](docs/promises)
holds the text of each and the test that holds it.

## The OpenWrt family

Packages that run on the OpenWrt router itself. Each works alone.

- [hermes-openwrt](https://github.com/TAIPANBOX/hermes-openwrt): Hermes Agent as a native OpenWrt
  service, no Docker, with a LuCI page and Telegram.
- [openwrt-mcp](https://github.com/TAIPANBOX/openwrt-mcp): an MCP server on the router: seventeen
  tools under standing policies, and config changes that roll back unless confirmed.
- [openwrt-llm-gateway](https://github.com/TAIPANBOX/openwrt-llm-gateway): the house's model servers
  behind one name on the router, with a key per device.
- [rollcall](https://github.com/TAIPANBOX/rollcall): the routers of one site watch each other and
  report an outage through whichever of them is still online.
- [netryx](https://github.com/TAIPANBOX/netryx): a home network console: which device went where,
  and rules, time limits and quarantine for it.

## License

To report a vulnerability: [SECURITY.md](SECURITY.md).

MIT, see [LICENSE](LICENSE). The data files a package carries come with their own licences in
`/usr/share/netryx/NOTICE`: the address table from iptoasn.com (public domain), the IEEE vendor
list, the v2fly domain list (MIT) and Simple Icons (CC0), with those of the libraries in the binary (Go,
preact).
