# The promise about the running console

- **The console runs without its data files.** A missing or unreadable
  address table, app map or vendor list is logged, and the connections are
  still counted and shown, with the country `--` and the app Unknown; with
  the files present a connection gets its country, organisation and app.
  (test: `TestMissingDataFilesDegradeNotFail`, `TestDataFilesNameTheFlows`)
- **A stop loses nothing that was counted.** On SIGTERM or SIGINT the
  history is written, the open hour included, and only then is the rule
  removed, and nothing is written after that; while running, each hour is
  written by the first minute tick after it closes, so a power cut loses at
  most the hour in progress. (test: `TestStateIsSavedOnShutdown`,
  `TestClosedHoursAreWrittenWhileRunning`, `TestNothingIsSavedAfterShutdown`;
  the order inside serve's signal handler is not enforced by a test)
- **History written before the clock was set is loaded once it is.** Files
  later than the clock are set aside at start, and the minute tick loads them
  as soon as the clock passes them; the same error is logged once, not every
  minute. (test: `TestHistoryWrittenBeforeTheClockWasSetIsLoadedOnceItIs`,
  `TestHistoryErrorsAreLoggedWhenTheyChange`) Every load and save of the
  history runs under one mutex. (not enforced by a test)
- **Home is every network the router serves, and its own addresses.** The
  networks are read from all interfaces except those holding a default route
  or reported by ubus as the WAN device, so a guest bridge and the global
  IPv6 prefix are home and the ISP's side of the WAN subnet is not; they are
  re-read every 10 s. (test: `TestTheRoutersOwnAndLANAddressesAreLocal`)
- **Latency is no data until a probe has replied**, never 0 ms; the WAN tile
  takes latency, jitter and loss from one `ping -c 1 -W 1 --` every 10 s, IPv6
  from the wan6 interface, and the rates from the line's counters.
  (test: `TestTheWANTileGetsLatencyFromTheProber`)
- **By default the probe contacts no third party**: it goes to the WAN's
  default gateway from ubus; a configured `ping_target` replaces it, and is
  taken only as an address or a host name, never as an option.
  (test: `TestTheProbeTargetsTheGatewayByDefault`, `TestAProbeTargetCannotBeAnOption`)
- **Only the router's own names reach the console.** Every route sits behind a
  Host check: localhost, loopback, the listen address, the router's own
  house-side addresses, and its own host name alone or in its local domain
  (`flint2`, `flint2.lan`; case-insensitive, any port, a trailing dot as for
  localhost) pass, anything else (a rebound name, `evil.lan`, the WAN address)
  gets 421 with no detail. The host name is read from
  `/proc/sys/kernel/hostname` and the domain from `dhcp.@dnsmasq[0].domain`
  (`lan` when unset), every 10 s with the interfaces; a host name that is not
  one DNS label admits nothing. (test: `TestAForeignHostIsRefused`,
  `TestTheRoutersOwnNameReachesTheConsole`; @decided 2026-11-22: the router's own
  host name and its local-domain form are admitted; a page elsewhere cannot send
  that Host without controlling the house's resolver)
- **A request that arrived outside the house is refused**: on 0.0.0.0 or ::
  the console listens on the WAN address too, and the Host header is the
  client's to write, so the address the connection was made to must be
  loopback, the listen address or one of the router's house-side addresses,
  or the answer is 421; serve logs the warning at start. The default listen is
  loopback. (test: `TestARequestArrivingOnTheWANAddressIsRefused`)
- **A command cannot flood or hold the service**: what ubus or ping prints is
  kept up to 1 MiB and the rest drained, and a child left holding the output
  pipe is cut off 2 s after the command exits or its deadline passes, with
  what it printed before kept. (test: `TestExecRunCapsItsOutput`,
  `TestAHungChildIsCutOffAfterItsDeadline`)
- **Byte accounting is switched on by the init script and left on** after
  the service stops (`net.netfilter.nf_conntrack_acct=1`); the service logs
  when it finds it off. (not enforced by a test)
- **The heap has a soft limit from the config**: the init passes
  `memory_limit` as `GOMEMLIMIT` in procd's one env with the scrape token;
  empty sets none. Left out of the config, or 'auto', it follows the router's
  RAM: 128MiB up to 768 MiB of MemTotal, 160MiB above it and whenever
  MemTotal cannot be read; a value in the config always wins. Accepted is a whole number above zero
  with B or KiB (at most 15 digits), MiB (at most 12) or GiB (at most 9), so
  the runtime's int64 of bytes never overflows; anything else is logged and
  sets none.
  (test: `TestTheMemoryLimitReachesTheServiceAsGOMEMLIMIT`, `TestTheMemoryLimitFollowsTheRoutersMemory`;
  @decided 2026-11-26: the default follows the router's RAM;
  measured on the Flint 2, docs/flint2-measured.md sections 6 and 8: the
  all-countries apply peaked at 241.9 MB without the limit and 158.0 MB with it;
  at five limits in a forge clone, docs/apply-memory-measured.md: 226.0 MB
  without, 184.4 at 160MiB, 153.5 at 128MiB, 129.6 at 96MiB, 121.2 at 64MiB
  with the collector running without pause; on a 512MiB clone,
  docs/small-router-memory-measured.md, every country at 160MiB had nft taken
  by the OOM killer and the apply refused, and at 128MiB applied with 42 MB to
  spare)
- **Speed now is the line's average over the window** (1, 3 or 10 minutes),
  from every 10 s reading of the WAN counters (at most 64 kept, a clock set
  back or another device starting afresh), each weighted by the seconds it
  covers; the last reading is shown small beside it, and before any reading
  the tile says it is the last 10 s. (test: `TestTheWindowAveragesTheLineOverItsSpan`,
  `TestTheWindowKeepsTenMinutesAtMost`, `TestAClockSetBackStartsTheWindowAgain`,
  `TestTheSpeedTileIsTheWindowsAverage`, `TestTheWANTileAveragesTheLineOverTheWindow`;
  the page: "Speed now is the line's average over the window" in `web/src/view.test.ts`)
- **One answer to "whose is this address"**, shared by the flow table, the
  finished totals and the client list: the router's own addresses are the
  device `router`, else the hardware address the capture saw, else the
  neighbour table's, else a DHCP lease's. Only a source at home that is not
  the router is a client; the client list never has a row without a hardware
  address, and lists a device while its flows move bytes. The API marks
  every history key that is not a MAC (`other`, `router`) as a service row.
  (test: `TestADeviceKnownOnlyFromTheNeighbourTableHasItsRate`,
  `TestTheRoutersOwnTrafficIsTheRouter`, `TestFinishedCountsOnlyTheHousesOwnDevices`,
  `TestEachDeviceAppearsOnce`)
- **Online is seen, moving or reachable**: last seen within 5 min, a live
  flow that moved bytes within 5 min, or REACHABLE in the neighbour table.
  "New in 24 h" is null until the service has run 24 h. Connection events
  the kernel could not deliver are logged when their count changes and
  shown as `lostEvents`. The app `unknown` is always named Unknown, never
  after one flow's organisation. (test: `TestALongDownloadKeepsADeviceOnline`,
  `TestAReachableNeighbourIsMarked`, `TestNewDevicesWaitForADayOfRunning`,
  `TestLostEventsAreLoggedWhenTheyChange`, `TestLostConnectionEventsAreShown`,
  `TestUnknownIsNeverNamedAfterOneFlow`)
- **A write from the console is the batch the agent writes.** POST and PUT
  of a rule or an allowance write the whole section (`Replace`, so an option
  left out is gone) through `uci -q batch` with the text on stdin, after the
  model has read the would-be config and found the rule valid; an invalid rule
  is a 400 and nothing is written. An allowance always carries a `rule` option,
  written `'*'` for every rule, which `POST /api/allow` must be asked for
  (a request without a rule or with an empty one is a 400): only an explicit `'*'` is every rule, so a
  section with an empty rule or none (an empty uci set deletes the option, a
  hand edit, a cut-short config) opens nothing, is never migrated, and is
  listed with why by `GET /api/allow` and on the Rules screen, as is one
  whose member, time or length cannot be, and a cut names a live flow of that MAC and no
  other. (test: `TestARuleWrittenThroughTheAPIIsTheBatchTheAgentWouldWrite`,
  `TestPUTWritesTheWholeSectionSoAnOmittedOptionIsGone`,
  `TestAnInvalidRuleIsRefusedBeforeItIsWritten`, `TestAnAllowanceEndsOnItsOwn`,
  `TestAnAllowanceForEveryRuleIsWrittenAsAStar`, `TestAnAllowanceWithoutAnExplicitRuleIsNotInForce`,
  `TestAnAllowNeedsAnExplicitRule`, `TestAllowancesThatOpenNothingAreListed`,
  `TestCutIsOnlyForTheDevicesOwnFlows`, `TestTheConsoleWritesTheBatchOnStdinThenReloads`,
  `TestAWriteRouteIsReachableOnlyThroughTheGate`)
- **A device's group is shown by its name**, on the clients list and the
  device's card, and found by it in the search; a group the list does not know
  keeps its id. (the page: "a device's group is shown by its name, not its id"
  in `web/src/format.test.ts`)
- **A client shows how it is connected**: a wired one names the bridge port
  its address was learned on (read from `brforward`, no tool needed), a Wi-Fi
  one its network's name from hostapd, and the bridge's own addresses are
  not clients. (test: `TestClientsShowTheirPortOrTheirNetwork`)

- **A page left open across an upgrade learns of it**: build.sh writes the
  page's build (a digest of its sources) into the bundle and beside it, every
  API answer names the build served (`X-Netryx-Build`), and a page that sees
  another offers a reload; on the login, where nothing is lost (a restart ends
  the session), it reloads itself, once for each build. (test: `TestEveryAnswerNamesTheBuildServed`,
  `TestTheBuildIsReadFromBesideThePage`; the page: "a page left open across an
  upgrade is told the router serves a newer one" in `web/src/api.test.ts`)
