# The promise about login

- **Every view needs a session**; only the login form is open: `/`, `/app.js`,
  `/style.css`, the icons, and exactly the chunks the page's script imports
  statically, which `web/build.sh` lists in `first-screen.txt` beside the
  page (a chunk loaded on demand stays closed), so the form loads before
  anyone signs in. (test: `TestEveryViewNeedsALogin`, `TestOnlyTheLoginFormIsOpen`,
  `TestTheLoginFormsOwnChunksAreOpen`, `TestTheFirstScreensChunksAreReadFromBesideThePage`,
  `TestTheLoginFormLoadsWithoutASession`; gate: `scripts/login-assets.sh`, run by
  `web/build.sh`, with its cases in `scripts/gates-have-teeth.sh`; the first open
  in a browser: `scripts/lab/login-first-open.mjs`)
- **Writes need the grant and the session's token**, and a write route is
  reachable only through that gate.
  (test: `TestAWriteNeedsTheGrantAndTheToken`, `TestAWriteRouteIsReachableOnlyThroughTheGate`)
- **The cookie never carries the rpcd session**, only an opaque handle, and a
  slow or failed login leaves no session. (test: `TestTheCookieIsNotTheRPCSession`,
  `TestASlowLoginLeavesNoSession`, `TestAnRPCFailureIsNeverALogin`)
- **Sessions survive a restart of netryx, in RAM only**: the table of
  handles and the CSRF secret are kept in `/tmp/netryx/sessions.json` (gone
  with a reboot), written whole (a temporary file renamed over it), 0600 in a
  0700 directory; read back only when the file and its directory belong to
  netryx's own uid and no one else may write them (nor read the file), and
  the file is plain, whole and well formed, otherwise ignored with the reason
  logged. A logout and a session rpcd has let go leave the file, written in
  the same critical section as the table; a write that fails removes the file
  (fail closed), but only from netryx's own directory, never through a link or
  in a directory others can write; a handle twice loads once; rpcd still decides on every
  request. (test: `TestASessionSurvivesARestart`, `TestAFailedWriteLeavesNoStaleSessions`,
  `TestAFailedWriteRemovesNothingOutsideItsOwnDirectory`, `TestAFailedWriteRemovesNothingInADirectoryOthersCanWrite`,
  `TestTheSessionsFileIsPrivateAndWrittenWhole`, `TestASessionsFileOthersCouldTouchIsNotLoaded`,
  `TestEndedSessionsLeaveTheFile`, `TestOnlyWellFormedSessionsAreLoaded`; @decided
  2026-11-22: sessions are kept across a restart of netryx)
- **A LuCI user opens the console with a code, once, and LuCI stays the only
  sign-in**: LuCI's Network console page calls the ubus object `luci.netryx`
  (rpcd plugin `/usr/libexec/rpcd/luci.netryx`, running `netryx rpcd-luci`;
  named apart from `netryx`, so a grant for `netryx.*` never reaches it; ACL
  `luci-app-netryx` grants that one call), whose only method `handoff` mints
  a 128-bit code for the caller's own rpcd session (put in by uhttpd; a
  session sent in the arguments is refused by rpcd, measured) and the user
  rpcd says it is, and to the nonce the page put in the browser's
  `netryx_handoff` cookie (Max-Age 60), so the code opens only in that browser;
  a wrong or missing nonce spends the code, and every redeem clears the
  cookie. Only the SHA-256 of the code and of the nonce are kept, as a 0600 file in
  `/tmp/netryx/luci` (0700), at most 32 pending; it is good for 30 s after it
  was made and not before, for one redeem (the rename takes it), never
  logged, and taken only as JSON by `POST /api/login/luci`, limited as logins
  are. The console then asks rpcd that the session is alive and may view; a
  session it opens this way is lent: signing out or being pushed out never
  ends LuCI's session, and it stays lent across a restart. The page reads the
  code from the fragment only (`#luci=<32 hex>`) and replaces the address and
  its history entry before redeeming. A console on loopback only gets no code.
  (test: `TestASignedInLuCIUserOpensTheConsoleWithACode`, `TestACodeOpensOneSessionOnly`,
  `TestAnExpiredCodeOpensNothing`, `TestACodeForADeadOrForeignSessionOpensNothing`,
  `TestACodeForAUserWithoutTheViewGrantOpensNothing`, `TestAHandedOffViewerCannotWrite`,
  `TestLeavingTheConsoleKeepsTheLuCISession`, `TestTheCodeIsNeverLoggedAndOnlyTakenAsJSON`,
  `TestHandoffRedeemsAreRateLimited`, `TestALentSessionStaysLentAcrossARestart`,
  `TestACodeSentToAnotherBrowserOpensNothing`, the
  `internal/handoff` tests, `TestAHandoffIsMintedForTheCallersOwnSession`,
  `TestAHandoffWithoutAGoodSessionMintsNothing`, `TestAHandoffSaysWhenTheConsoleIsNotReachable`;
  the page: "a code from LuCI is read from the address fragment only" in `web/src/api.test.ts`;
  gate: `scripts/package-sane.sh` requires the plugin (0755), the ACL as shipped, the menu
  entry and the page; @measured netryx-lab 2026-11-22: LuCI login, the menu, the code
  redeemed, the address left at `#/`, the same code 401, LuCI's session alive after the
  console's logout; @decided 2026-11-22: LuCI stays the only authorisation, no second login)
- **On a house-side address the console speaks https**: with uhttpd's
  certificate when both files exist, otherwise with its own self-signed
  ECDSA P-256 certificate made once in `/etc/netryx` (key 0600, kept across
  restarts and sysupgrades). One port answers both: a TLS handshake is the
  console; plain http from loopback (the SSH tunnel) is served as it is; plain
  http from the house gets a 308 to https on the same port, for the router's
  own names only (`http_redirect '0'`: a 400 saying to use https); a
  connection silent for 5 s is let go; an accept error short of the listener
  closing (out of descriptors) is a pause, never the end of the port. No HSTS. Serve writes how it listens to
  `/tmp/netryx/console.json` for LuCI's page.
  (test: `TestWithoutUhttpdsPairTheConsoleMakesItsOwn`, `TestUhttpdsPairIsPreferred`,
  `TestTheLoopbackTunnelStaysPlain`, `TestPlainHTTPOnTheHTTPSPortIsSentToHTTPS`,
  `TestASilentConnectionIsLetGo`, `TestRunningOutOfDescriptorsDoesNotCloseThePort`; @measured netryx-lab 2026-11-22: own certificate
  made, https on :8788, plain http from the router 200, to the LAN address 308, a
  foreign Host 421)
- **The console's own TLS is 1.3 only.** Both ends are ours (a browser and the
  router), so a 1.2 client is refused, which keeps an active attacker from
  talking the hybrid X25519MLKEM768 that Go offers by default down to a
  classical key exchange; `CurvePreferences` is never set. netryx's own clients
  of non-Go peers are not covered and stay as they are: rpcd behind uhttpd on
  loopback (`internal/auth/rpc.go`), Telegram and the favicon sites.
  (test: `TestTheConsoleRefusesATLS12Client`,
  `TestTheConsoleNegotiatesTLS13WithTheHybridKeyExchange`; gate: the same two
  tests, planted with `MinVersion: tls.VersionTLS12` in
  `scripts/gates-have-teeth.sh`)
- **A session nobody uses ends**: the page sends the seconds since a person
  last used it (`X-Netryx-Activity`: mouse, key, focus, the tab shown) with
  every request, a change counts as use only with the session's token, and a session with no use for
  LuCI's session time (`IdleLimit`) is ended before rpcd is asked anything,
  answering 401 `idle`: netryx's own rpcd session is destroyed, a lent one
  only let go, so LuCI's timeout ends it once nothing touches it. Polling
  alone moves nothing, the last use is kept across a restart, and use reported
  after the limit revives nothing. (test: `TestPollingAloneDoesNotKeepASessionAlive`,
  `TestActivityKeepsTheSessionAlive`, `TestActivityAfterTheLimitDoesNotReviveTheSession`,
  `TestAWriteIsActivity`, `TestAChangeWithoutTheTokenIsNotActivity`, `TestAnIdleLentSessionIsLetGoNotEnded`, `TestIdleTimeSurvivesARestart`;
  the page: "each request says how long ago a person last used the page" in `web/src/api.test.ts`)
- **A session lasts as long as LuCI's**: the login asks rpcd for
  `luci.sauth.sessiontime` (an hour when unset or not between five minutes and
  a day), not rpcd's five minutes. (test: `TestASessionLastsTheSessionTimeAsked`,
  `TestTheSessionsLastAsLongAsLuCIs`)
- **Logins are limited**: per address in the house, per /64 outside, in a
  bounded table. (test: `TestLoginIsRateLimited`, `TestHouseIPv6LoginsAreCountedPerAddress`,
  `TestAnOutsideIPv6NetworkSharesItsAttempts`, `TestTheLoginTableIsBounded`)
- **Without rpcd the console reads from loopback and changes nothing**, and
  the house gets no door. (test: `TestWithoutRPCLoopbackReadsAndNothingChanges`,
  `TestNoRPCKeepsTheConsoleOnLoopback`)
- **Metrics leave loopback only with the token**, and the token is never on the
  command line. (test: `TestMetricsAreOpenOnLoopbackOnly`, `TestTheInitCommandLineIsParsedAsWritten`)
- **The agent reads over a root-only socket that serves no write.**
  (test: `TestTheSocketIsRootOnly`, `TestTheSocketServesNoWriteRoute`)
- **The agent reads over ubus, and only reads**: the rpcd plugin
  `/usr/libexec/rpcd/netryx` registers the object `netryx` with the six reads
  of `netryx ctl` (status, devices, rules, alerts, apps and usage, the last
  two taking only a MAC) and nothing else; anything else is an error object
  before the socket is asked, a service that cannot answer is an error object,
  never an empty answer, and the console's rpcd ACL grants no call of the
  object. The read grant is openwrt-mcp's `ubus_call` with `netryx.*`, never
  `exec`, which the hermes-agent package never grants its client. `devices`
  and `rules` come keyed by MAC and by id, since openwrt-mcp cuts every list
  of an answer over 8 KiB to 16 entries and keeps every key of an object; an
  answer over 256 KiB is an error object, never a message ubusd drops.
  (test: `TestTheUbusObjectOffersTheSixReadsOnly`, `TestAUbusCallAnswersWhatCtlReads`,
  `TestTheDevicesAndRulesComeKeyedSoOpenwrtMcpCutsNoRow`, `TestAnAnswerLargerThanUbusCarriesIsAnError`,
  `TestAUbusCallRefusesAnythingElseBeforeAsking`, `TestAUbusCallSaysWhenTheServiceCannotAnswer`,
  `TestTheConsolesACLGrantsNoCallOfTheUbusObject`; gate: `scripts/package-sane.sh`
  requires the plugin, mode 0755, running `netryx rpcd`)
- **The console shows the router's time.** (test: `TestTheSessionCarriesTheRoutersZone`,
  `times are in the zone the router names` in `web/src/format.test.ts`)
- **The login says when the password would cross the house unencrypted**
  (the page served over http). (the page: "the login warns when the password
  would cross the house network in the clear" in `web/src/rules.test.ts`)
