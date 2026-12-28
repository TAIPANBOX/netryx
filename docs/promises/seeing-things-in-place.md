# The promise about seeing things in place

- **A list row's last hour is one pass over the minutes**: `Sparks` answers
  every client's or app's hour in steps of two minutes at once, a step is
  bytes down and up together, and the steps before the store's first minute
  are said (`known`), never drawn as a quiet house; a row that moved nothing
  has its hour, all zero; the folded row has none.
  (test: `TestSparksAreEachKeysMinutesInSteps`, `TestAnEmptyStoreKnowsNoStep`,
  `TestTheListsCarryAnHourOfSparkline`; the page: "a list's hour is drawn only
  from where the router began counting" in `web/src/live.test.ts`)

- **Anything named can be found by typing**: Cmd+K, Ctrl+K or "/" outside a
  text field opens a search over the clients, apps, categories, countries,
  networks, domains, groups and rules the page can read, by name or by an
  address, MAC, hostname or AS number; the whole name first, then its start, a
  word's start, inside it, then what else identifies it; at most 12; folded
  rows and unknowns are never things. (the page: `web/src/search.test.ts`)

- **A name shows a card after 400 ms of a resting mouse**: the thing is read
  from the link's own address (a screen that is not one thing has none), its
  facts from that thing's own read over the last day, kept 30 s; a click on the
  card keeps it until its X, Esc, a click elsewhere or another screen; touch
  shows none. (the page: `web/src/hover.test.ts`; the timing itself is not
  enforced by a test, seen in the lab)

- **A thing's view says where it sits**: a chain of chips names the path the
  owner took (`from`) or the screen it belongs under, then the thing, then what
  it belongs to (an app's category, a network's countries, a domain's apps, a
  client's group), each a link; folded rows and unknowns are no parent.
  (the page: "a thing's view names what it belongs to, each a link" in
  `web/src/entity.test.ts`)

- **Two or three clients compare side by side** at `#/compare?mac=..`: at
  most three, each MAC once, nothing that is not a MAC; a fourth tick is
  refused rather than pushing one out unseen. (the page: `web/src/compare.test.ts`)

- **A person is whose a device is, and nothing more**: a `person` section
  (`name`, `list mac`) the console writes through the same gate as groups
  (grant and token), the whole section at a time; MACs are read as the model
  reads them, a device is one person's at most (a second is refused and named;
  a config written by hand with a device twice gives it to the first), at most
  32 people of 32 devices, and deleting a person leaves devices, groups and
  rules as they were. (test: `TestAPersonIsWrittenAndReadBack`,
  `TestADeviceBelongsToOnePerson`, `TestDeletingAPersonLeavesDevicesAndRules`,
  `TestAPersonSurvivesARestart`, `TestAWriteRouteIsReachableOnlyThroughTheGate`;
  @decided 2026-11-22: a person is kept in UCI, written only by the owner's action)
- **The last hour of minutes survives a restart of netryx, in RAM only**: a
  graceful stop writes it to `/tmp/netryx/minutes.json` through
  `internal/ramfile` (the same private, whole-file, owner-checked writes as
  `sessions.json`), the start reads it before any delta and takes the file
  away; only minutes inside the kept hour of the new clock are taken, none
  ahead of it, each held to the minute's key cap, and the hours take nothing
  from it; a reboot empties it and the lists say since when they count.
  (test: `TestTheMinutesSurviveARestart`, `TestLoadedMinutesKeepToTheRingAndTheClock`,
  `TestALoadedMinuteIsHeldToTheKeyCap`, `TestTheMinutesAreKeptInRAMAcrossARestart`;
  the file checks: the `internal/auth` session store tests, now over `internal/ramfile`)
- **Compare's Now is the window's average**, with the window switch, right now
  beside it; its busiest app, group and countries are links. (the page:
  "the comparison lines up what tells devices apart, each name a link" in
  `web/src/compare.test.ts`)
