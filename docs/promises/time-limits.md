# The promise about time limits

- **A limit counts minutes of real use.** A minute counts for a device and an
  app when the app moved at least 64 KB for it in that minute, up and down
  together; a minute counts once it has closed, a late delta for a minute left
  behind is not counted, and only hardware addresses are counted, so an
  address or a service key never reaches the kernel's `spent_<id>` set.
  (test: `TestAMinuteCountsAtSixtyFourKilobytes`, `TestOnlyHardwareAddressesAreCounted`,
  `TestASpentKeyThatIsNotAMACNeverReachesTheScript`)
- **At the limit only that app is blocked, until the router's midnight.** A
  member whose minutes for the rule's apps reach its minutes is put in
  `spent_<id>` with a timeout to the next local midnight (by the calendar, so
  a 23 or 25 hour day is right), its flows of those apps are cut, an allowance
  for the rule lets it through, and the count restarts at local midnight.
  (test: `TestALimitBlocksAtItsMinutesAndCutsThatAppOnly`, `TestALimitBlocksOnlyTheSpentMembersUntilMidnight`,
  `TestUsageRestartsAtLocalMidnight`, `TestAnAllowanceLiftsASpentLimit`)
- **A graceful stop keeps the day's count**; a start reloads it only on the
  same local day, and a power cut gives the day's time back.
  (test: `TestUsageSurvivesAGracefulRestart`, `TestUsageIsReloadedOnlyOnTheSameDay`)
- **The console shows what blocks**: a device's usage is one row per limit
  rule with the sum of its apps' minutes, the number the block is decided on,
  and lists only the apps that were used.
  (test: `TestALimitShowsItsTotalAndTheAppsInUse`, `TestUsageIsPerDevice`;
  the page: "a limit's usage names the apps that were used" in `web/src/rules.test.ts`)
