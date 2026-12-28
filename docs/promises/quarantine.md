# The promise about quarantine

- **A device never seen before is held from its first frame**: every
  Ethernet source on the house interfaces that is not in `approved` (the
  baseline plus `approved '1'` devices) gets the isolation above, in both
  tables; no set grows with newcomers. A tunnel (no Ethernet header) is never
  held, and an empty approved set never holds anyone.
  (test: `TestQuarantineHoldsAnUnknownSourceFromItsFirstFrame`, `TestATunnelIsNeverQuarantined`,
  `TestAnEmptyApprovedSetNeverHoldsTheHouse`, `TestQuarantineHoldsInTheBootRules`;
  measured docs/stage2c-measured.md section 3, and on the Flint 2 with a
  newcomer on real Wi-Fi and through a reboot, docs/flint2-measured.md section 4)
- **The house of install day is approved**: the baseline is the inventory,
  the week's history, the devices named in the config and in `labels.json`
  when quarantine first runs, and for 24 hours a device
  seen for the first time joins it; the quarantine holds from the first tick
  after that day. (test: `TestADeviceNamedInTheConfigIsInTheBaseline`, `TestLabelledDevicesAreKnown`,
  `TestTheDevicesKnownAtInstallAreApproved`,
  `TestADeviceAsleepOnInstallDayIsNotQuarantined`, `TestQuarantineStartsWhenTheGraceEnds`,
  `TestTheQuarantineSeesTheInventoryAndTheWeeksHistory`)
- **Only the house is watched**: each tick sees the inventory's devices on a
  house port or Wi-Fi or with a house address (not link-local); the week's
  history feeds only the baseline; a device with no last-seen time is seen
  now. (test: `TestTheQuarantineSeesOnlyTheHouse`, `TestTheHistoryFeedsTheBaselineAndNeverTheTicks`,
  `TestANewcomerWithNoTimeIsStillListed`; found in the live run, docs/stage2c-measured.md section 7)
- **A newcomer is listed in New and told once; one approval lets it in.**
  The console's list is bounded at 1024 (a device gone 7 days drops off) and
  an overflow is told once; New is built in and never written.
  (test: `TestADeviceNeverSeenBeforeIsQuarantined`, `TestANewDeviceRaisesOneEvent`,
  `TestAnApprovedDeviceLeavesQuarantine`, `TestAnApprovedMACIsNeverPending`,
  `TestAFloodOfNewMACsIsBounded`, `TestAPendingDeviceGoneForAWeekDropsOff`,
  `TestTheNewGroupIsBuiltInAndReadOnly`, `TestADeviceCanBeIsolatedAndApproved`)
- **A damaged baseline never locks the house out, nor lets a held device
  in**: it is rebuilt with a new 24-hour grace and told, the MACs held since
  (`held-macs.json`) are never part of a rebuild or a grace and are isolated
  by name through that grace; an unreadable or unwritable baseline is tried
  again at each tick and told as quarantine_off; no baseline is taken before
  the clock is set (2026-01-01), a good one is read whatever the clock says,
  and a clock set back never reopens the grace.
  (test: `TestADamagedBaselineNeverQuarantinesTheHouse`, `TestARebuiltBaselineNeverApprovesAHeldDevice`,
  `TestAHeldDeviceStaysHeldThroughARebuiltBaseline`, `TestAnUnreadableBaselineIsTriedAgainAndTold`,
  `TestADamagedBaselineThatCannotBeWrittenIsToldAsOff`, `TestTheBaselineWaitsForTheClock`,
  `TestAGoodBaselineIsReadBeforeTheClockIsSet`, `TestAClockSetBackNeverReopensTheGrace`)
- **The console shows held only what the kernel holds**, and says what the
  quarantine does now (holds, first day until when, or off with the reason).
  (test: `TestTheConsoleSaysHeldOnlyWhileTheKernelHolds`, `TestAListedDeviceTheKernelDoesNotHoldIsNotShownHeld`;
  the page: "the quarantine says what it does now" in `web/src/security.test.ts`)
- **A flood is one alert**: more than five newcomers in one look are one
  new_devices alert with the count (repeated at most hourly); a full list
  makes room from a device unseen for an hour.
  (test: `TestAFloodOfNewcomersIsToldOnce`, `TestAFullListMakesRoomForANewDevice`, `TestASecondFloodLaterIsToldAgain`)
- **The device in use cannot isolate itself** (409): it would lose the
  console, LuCI and SSH. A new phone that is the owner's only device cannot
  approve itself either: approve it from another device or turn the
  quarantine off. (test: `TestTheDeviceInUseCannotIsolateItself`)
- **A likely-same device is a hint**: named only for a randomised MAC never
  seen together with the known device of its hostname, and shown as coming
  from the name the device gives itself.
  (test: `TestARotatingMACNamesTheLikelyDevice`, `TestALikelySameDeviceIsNamedOnlyWhenItCouldBeTheSame`;
  the page: "a quarantined device with a known hostname names the likely device" in `web/src/security.test.ts`)
- **The agent cannot open it**: only the sections named `alerts` and
  `quarantine` are read, and agent device sections are ignored, so the agent
  cannot silence alerts, open the quarantine, approve or isolate a device; it
  reads alerts with `netryx ctl alerts`.
  (test: `TestTheAgentCannotSilenceAlertsOrOpenQuarantine`, `TestCtlAlertsIsReadOnly`)
