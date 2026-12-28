# The promise about icons and the live view

- **Icons never make the page load from outside.** The console serves them
  itself under `/icons/`, behind the Host check: exactly `manifest.json` and
  `<id>.svg` come from the pack built into the binary, every other
  `/icons/<id>` (ids may carry a dot, never `..`) is a favicon read from
  `<state>/icons` and from nowhere else, typed by its stored kind, with
  `nosniff`, `Content-Security-Policy: default-src 'none'` and a day's
  caching; anything else is 404. (test: `TestFetchedIconsAreServedOnlyFromTheStateDir`,
  `TestUIHeadersForbidOutsideLoads`)
- **Only the router fetches, and only favicons.** Only for apps whose meta
  icon is `fav`, only while `fetch_icons` is on (default on, the config says
  what it does), from one goroutine, sequentially, 10 s per site and 2 s
  between sites actually asked (a kept icon or a failure that holds costs no
  request and no pause), a first pass 2 minutes after the start once the
  clock reads past 2026-01-01 (re-checked every minute), then daily.
  https on the default port only, to the brand's host or a subdomain, at most
  3 redirects, public addresses only, at most 64 KiB, PNG, ICO, JPEG, GIF or
  WebP by magic bytes, never SVG; a site's failure is retried after 7 days.
  A network error (no answer from the resolver, no route, no answer in time)
  is not the site's failure and is not recorded, and 3 in a row end the pass;
  a name that does not exist, a refused connection, and a site that took
  the connection and then said nothing are the site's. So
  a router booting before its line is up holds nothing against the brands.
  (test: `TestAFaviconIsFetchedOnceAndKept`, `TestAFaviconMustBeASmallRasterImageFromTheBrandsOwnSite`,
  `TestAFailureIsNotRetriedForAWeek`, `TestHostileIdsAndDomainsAreRefused`,
  `TestTheFetcherNeverConnectsToPrivateAddresses`, `TestOpenNeverReadsOutsideTheIconDir`,
  `TestANetworkErrorIsNotTheSitesFailure`, `TestAnUnansweredSiteIsNotTheSitesFailure`,
  `TestASiteThatConnectsAndThenSaysNothingIsItsOwnFailure`,
  `TestDueSaysWhetherASiteWouldBeAsked`, `TestIconFetchingCanBeTurnedOff`,
  `TestTheIconLoopKeepsItsPace`, `TestABootWithoutTheInternetCostsNoIcons`)
- **The bundled icons are regenerated, never copied**: each SVG is written
  afresh from the Simple Icons path data, which must match
  `^[MmLlHhVvCcSsQqTtAaZz0-9.,\s+-]+$`, and a slug missing from Simple Icons
  is an error. (test: `TestIconsAreRegeneratedNotCopied`,
  `TestPathDataWithMarkupIsRefused`, `TestAMissingSlugIsAnError`)
- **The router works harder only while someone watches.** One goroutine takes
  every dump; it waits 2 s while a live poll came in within the last 10 s and
  the configured `-sync` (5 s) otherwise, and a `-sync` below 2 s is never
  slowed. The first poll after nobody watched wakes the loop, so live mode
  starts at once. Any viewer on the house side that passes the Host check can
  keep the 2 s pace by polling; that is deliberate: the dump is one global,
  bounded read whoever asks, and a viewer cannot make it heavier.
  (test: `TestSyncSlowsDownWhenNobodyWatches`, `TestALivePollIsReported`)
- **Every setting in the config reaches the service as written.** The init
  script passes each option as `-name=value` (a boolean's value given as the
  next word would end the flag parse and drop every option after it), and
  serve refuses a command line with words left over, naming them.
  (test: `TestTheInitCommandLineIsParsedAsWritten`, which runs the init script
  with procd and uci stood in, parses its command line with serve's flags, and
  requires every option named in `netryx.config` to reach it, `log_group`
  as `-group` included)
- **The icons' licence travels with them**: `build.sh` ships
  `apps-meta.json` and writes the Simple Icons CC0 notice into `NOTICE`
  whenever the pack or the meta is in the package. (not enforced by a gate)
