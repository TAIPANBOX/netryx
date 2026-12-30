# netryx: what must stay true

Each promise below is a list of invariants; its file holds the text of each and
what holds it. A rule with nothing behind it is a wish, so anything there without
a `(gate:)` or `(test:)` is marked as not enforced, and that is a debt rather
than a decision.

## The promises

**Below are only the opening words of each invariant; the invariant is in the file
named under its heading.** Before changing code, open every promise the change can
touch. Find them by the function, set or file you are about to change:

```sh
grep -lF 'conntrack' docs/promises/*.md
```

A new invariant is written into its promise's file as `- **Opening words.** ...` with
what holds it, and its opening words are added below, in the same order. Long text
does not come back into this file: `scripts/promises-are-indexed.sh` holds its size.

### The promise to the household

`docs/promises/household.md`

- Only the start of a connection is ever copied, and only when it can be named.
- A flow's budget is refreshed, never recreated.
- Every set is bounded
- Reading the resolver is a setting
- The page fetches nothing from outside the router

### The promise about rules

`docs/promises/rules.md`

- Rules outlive the process.
- One transaction or none.
- A wrong rule is inactive with its reason, and the others apply.
- A country rule is never lifted by an allowance
- A window belongs to the day it starts
- A cut selects by the device's hardware address
- A cut connection stays cut, and only that connection.
- A missing data file never opens a block.
- An apply the router cannot hold is refused before nft runs.
- A rule held only by names says when names cannot be seen
- An ended rule takes no place.
- Every rule lists its live allowances
- A console write never races the agent's rollback
- The config is read as libuci reads it
- App sets learn only from the router's own resolver
- The agent and the console write the same UCI
- The enforcement itself on a router

### The promise about time limits

`docs/promises/time-limits.md`

- A limit counts minutes of real use.
- At the limit only that app is blocked, until the router's midnight.
- A graceful stop keeps the day's count
- The console shows what blocks

### The promise about DNS

`docs/promises/dns.md`

- Forced DNS sends the house's DNS to the router
- DoT (and DNS over QUIC on udp 853) is a security rule
- A filtered group is sent to the safe resolver only while it answers.
- The safe resolver's answers name traffic like the main one's
- The filters are the owner's.
- adblock-fast is switched, never installed

### The promise about isolation

`docs/promises/isolation.md`

- An isolated device reaches only the internet and the router's DNS (53, and 553 after a redirect), DHCP, NTP and IPv6 neighbour discovery.
- Isolation is a security rule
- The console says how far it reaches

### The promise about quarantine

`docs/promises/quarantine.md`

- A device never seen before is held from its first frame
- The house of install day is approved
- Only the house is watched
- A newcomer is listed in New and told once; one approval lets it in.
- A damaged baseline never locks the house out, nor lets a held device in
- The console shows held only what the kernel holds
- A flood is one alert
- The device in use cannot isolate itself
- A likely-same device is a hint
- The agent cannot open it

### The promise about alerts

`docs/promises/alerts.md`

- Each kind is told at most so often
- A try towards a blocked country is copied by the kernel
- An unusual upload is more than four times the week's hourly maximum and at least 200 MB in the hour that just closed
- Telegram goes through Hermes's bot to the owner only
- With the console chosen, the alerts say whether Hermes's bot was found
- An alert Telegram cannot take stays in the console with the reason
- Nothing is sent, and no upload alert is raised, before the owner's settings are read

### The promise about login

`docs/promises/login.md`

- Every view needs a session
- Writes need the grant and the session's token
- The cookie never carries the rpcd session
- Sessions survive a restart of netryx, in RAM only
- A LuCI user opens the console with a code, once, and LuCI stays the only sign-in
- On a house-side address the console speaks https
- The console's own TLS is 1.3 only.
- A session nobody uses ends
- A session lasts as long as LuCI's
- Logins are limited
- Without rpcd the console reads from loopback and changes nothing
- Metrics leave loopback only with the token
- The agent reads over a root-only socket that serves no write.
- The agent reads over ubus, and only reads
- The console shows the router's time.
- The login says when the password would cross the house unencrypted

### The promise to the operator

`docs/promises/operator.md`

- A run leaves the router as it found it
- The monitor never goes quiet without saying so.
- What is installed stays attached.
- A bridge with no port up never stops the service
- check asks the kernel, not itself

### The promise to whoever scrapes it

`docs/promises/whoever-scrapes-it.md`

- One series per device, never per destination.
- A falling figure is never a counter.

### The promise about the console's numbers

`docs/promises/consoles-numbers.md`

- A byte is counted once.
- A byte is never lost to waiting for a name.
- Bytes a pushed-out flow moves while out of the table are lost, and counted as lost.
- A reused key is a new flow
- Up is what the device sent
- Every flow is counted once
- Loopback is no flow
- Traffic with both ends at home is LAN, not WAN
- A dump row is a reading, never a NEW
- Bytes belong to the device that held the address while they moved.
- A flow's rate is its own
- The live ring is bounded

### The promise about the console's history

`docs/promises/consoles-history.md`

- The rollup adds up to the deltas it took.
- A series is answered at its own step wherever that ring is complete, and every point says the step it covers.
- Every table the rollup keeps is bounded, and bounding loses no byte.
- A ring forgets what it cannot hold, and counts it.
- For each app of a device the console knows where it went and how each domain was named
- Flash is written once per closed hour and once per closed day
- The history store fits its memory budget
- History survives a restart, and one bad file never empties the store.
- A restart never reads as a quiet house, nor as a fast one.

### The promise about the house's apps and destinations

`docs/promises/houses-apps-and-destinations.md`

- Apps lists what the house used, Destinations where it went
- One app or one country is its clients, places and traffic
- The clients of every row come from one pass over the history
- A row says which rules close it
- A row names clients before anything else

### The promise about clickable names

`docs/promises/clickable-names.md`

- Every name is a link to its screen
- A network's and a domain's page
- The line's card reads only the line
- The flows can be asked for a stretch of time and a network

### The promise about Client 360

`docs/promises/client-360.md`

- A client's name opens its card beside it
- The full view at #/client/<mac>

### The promise about calm live figures

`docs/promises/calm-live-figures.md`

- Now is the average over a sliding window
- The live flows rank by what they moved over the window
- Rows hold still

### The promise about seeing things in place

`docs/promises/seeing-things-in-place.md`

- A list row's last hour is one pass over the minutes
- Anything named can be found by typing
- A name shows a card after 400 ms of a resting mouse
- A thing's view says where it sits
- Two or three clients compare side by side
- A person is whose a device is, and nothing more
- The last hour of minutes survives a restart of netryx, in RAM only
- Compare's Now is the window's average

### The promise about the charts

`docs/promises/charts.md`

- A stretch picked on a chart is what the whole screen reads
- The mouse reads a chart without asking the router

### The promise about what is new for a device

`docs/promises/what-is-new-for-a-device.md`

- New is used since the start of yesterday and in none of the 29 days before

### The promise about a device's usual week

`docs/promises/devices-usual-week.md`

- Usual is the median of each hour of the router's week, from the daily files

### The promise about a device's rhythm

`docs/promises/devices-rhythm.md`

- Yesterday is set against the device's own median day

### The promise about interventions

`docs/promises/interventions.md`

- Every intervention on a device is journalled once, in one file appended to
- The journal fits the flash

### The promise about the daily file

`docs/promises/daily-file.md`

- One file per closed UTC day, written once and never again
- What it holds
- A router switched off is never read as a quiet house
- A file is checked whole before it is believed
- A month is kept
- One read, behind the login
- The daily file fits a small router

### The promise about what reaches a device

`docs/promises/what-reaches-a-device.md`

- A client's view says what reaches it from the internet

### The promise about the router's agent

`docs/promises/routers-agent.md`

- A question goes to the agent by its contract, with the router's own summary and nothing else
- The agent's answer and refusals reach the person in its words
- Only a session that may write asks

### The promise about the Network screen

`docs/promises/network-screen.md`

- Network shows how the router is wired, and only reads it
- No secret reaches the page
- What the router lacks is said
- The router is asked at most every 5 s
- A config that cannot be read is said so
- The internet line is the configured WAN
- The backup line's month is read from the daily files' closes

### The promise about the fixed tables

`docs/promises/fixed-tables.md`

- The address table and the vendor list cost the heap nothing
- A pack answers exactly as the text file did
- A pack is checked whole before it answers
- An install configured before the packs keeps its countries and makers
- The service's resident memory in the lab

### The promise about the running console

`docs/promises/running-console.md`

- The console runs without its data files.
- A stop loses nothing that was counted.
- History written before the clock was set is loaded once it is.
- Home is every network the router serves, and its own addresses.
- Latency is no data until a probe has replied
- By default the probe contacts no third party
- Only the router's own names reach the console.
- A request that arrived outside the house is refused
- A command cannot flood or hold the service
- Byte accounting is switched on by the init script and left on
- The heap has a soft limit from the config
- Speed now is the line's average over the window
- One answer to "whose is this address"
- Online is seen, moving or reachable
- A write from the console is the batch the agent writes.
- A device's group is shown by its name
- A client shows how it is connected
- A page left open across an upgrade learns of it

### The promise about icons and the live view

`docs/promises/icons-and-the-live-view.md`

- Icons never make the page load from outside.
- Only the router fetches, and only favicons.
- The bundled icons are regenerated, never copied
- The router works harder only while someone watches.
- Every setting in the config reaches the service as written.
- The icons' licence travels with them

### The promise about the package

`docs/promises/package.md`

- A package is a package
- The binary matches the architecture the package claims.
- Every file and directory of the package belongs to root
- The feed holds only what a feed is made of, under the key in `keys/`
- History survives a sysupgrade
- Removing the package removes the rules table, an upgrade never does
- Removal takes the safe resolver's section away and commits nobody's dhcp changes
- Isolation's bridge table has its module and goes with the package
- A filtered device in a zone whose input is REJECT still reaches the safe resolver
- The first screen stays small, whatever is added
- A package never ships the "not built" page by accident.
- The data files' licences travel with them
- An upgrade restarts what it upgrades.
- Build output never enters the repository.

### The promise about the console's writes

`docs/promises/consoles-writes.md`

- Every change carries the session's token and none is repeated after a 401.
- After a login the console returns to the screen the 401 interrupted
- A rule reads as what, who and when, and says why it is not working.
- Write controls are drawn only for a session that may write

### The promise about language

`docs/promises/language.md`

- Everything a person reads from netryx is English

## How work is done here

- **Everything that compiles in a loop runs in GitHub Actions**: the suite under
  `-race`, the mutants, the console page, the package and the cross builds for
  every architecture, and every gate with its teeth (`.github/workflows/ci.yml`,
  on every push and pull request, standard hosted runners only). A laptop edits
  and runs one quick test; forge keeps what needs a router, a lab VM or the house
  network (`scripts/lab/`, through `scripts/forge.sh`). (@decided 2026-11-27:
  the heavy gates of the public repositories moved from forge to Actions, to
  keep forge light)

- **A published screenshot never carries the lab line's private values**:
  `scripts/lab/console-shots.mjs` reads `~/netryx-shots.deny` (kept off the
  repository) and saves no page whose text holds any of them, nor anything
  without the file or with it empty. (not enforced by a gate: @measured
  2026-11-22 on forge, a deny list naming a value on the overview, an empty
  list and no list each stopped the run before the first image)

- Every scenario in `features/` names a test, and every named test exists.
  (gate: `scripts/scenarios-bound.sh`)
- Every gate goes red on its own planted fault, stays green on a good tree, and
  refuses to report success when its subject is missing.
  (gate: `scripts/gates-have-teeth.sh`)
- A new test is run against the broken code first. Where a defect is subtle,
  the fault is planted back and the test required to fail; the commit says
  which mutants were caught and which survived, and why.
- This file lists every invariant by its opening words, the text lives in
  `docs/promises/`, and this file stays under 40,000 bytes: it had grown to
  105 KB, and an agent reads the whole of it before its first word. (gate:
  `scripts/promises-are-indexed.sh`; @claude 2026-12-28, open to reversal)
