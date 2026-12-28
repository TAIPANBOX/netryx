# The promise about what is new for a device

- **New is used since the start of yesterday and in none of the 29 days
  before**: the apps and countries a device used since 00:00 UTC yesterday
  (read from the hour ring) that no day bucket from the 29 days before holds
  for that device, each with the hour it was first seen and its bytes since;
  the catch-alls (`other`, Unknown, `--`) and the house's own traffic (`LAN`)
  are not news, and nothing new is written to flash. A device the router has
  known for less than seven days is too new to tell, and says so; how long it
  has known it is the earlier of the inventory's first sight, which restarts
  with the service, and the history's (`FirstSeen`), which does not.
  (test: `TestNewKeysAreWhatADeviceUsedSinceTheSplitAndNeverBefore`,
  `TestADeviceSaysWhatIsNewForIt`, `TestADeviceSeenForLessThanAWeekIsTooNewToTell`,
  `TestFirstSeenIsTheFirstHourTheHistoryHoldsForTheDevice`, `TestWhatIsNewSurvivesARestartThatResetTheInventory`;
  the page: "what is new for a device says when it cannot tell" in `web/src/client360.test.ts`)
