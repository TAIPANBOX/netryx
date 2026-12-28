# The promise about the console's history

- **The rollup adds up to the deltas it took.** In every ring and both
  marginals the rows together equal the sum of the deltas taken, and a flow is
  counted once however many deltas it sends. Each device's own total holds
  while its bucket is under the key cap; in a flood the excess folds into
  `other`. A delta for an hour that has closed is not taken but counted in
  `Late()`, so nothing is shown that a restart would forget.
  (test: `TestTotalsEqualTheSumOfDeltas`, `TestFlowsAreCountedOncePerFlow`,
  `TestMarginalsAreBoundedInTotalUnderAFlood`, `TestALateDeltaForAClosedHourIsCountedAsLate`)
- **A series is answered at its own step wherever that ring is complete, and
  every point says the step it covers.** A step under an hour reads the
  minutes from the store's first delta and inside their ring, a step under a
  day the hours inside theirs; before that the next ring answers at its own
  step, and the coarse bucket the finer points begin inside holds its total
  less theirs, so nothing is counted twice. The API sends each point's
  `stepSec` and the page divides by it, never by the range's usual step.
  Top lists are read from the finest ring that reaches back to them.
  (test: `TestSeriesChoosesTheFinestRingThatCovers`, `TestARestartStillAnswersTheLastHourInMinutes`,
  `TestADayAndAWeekAreAnsweredAtTheirOwnSteps`, `TestTheSeriesSaysWhichStepItUsed`;
  the page: "a point is divided by the seconds it covers" in `web/src/geometry.test.ts`)
- **Every table the rollup keeps is bounded, and bounding loses no byte.**
  An hour or day names at most 5000 keys and a minute 1000; past that a new key
  folds into its device's `other`, and past twice that into one shared
  `other`, so an hour holds at most 10001 keys and a minute 2001. A marginal
  keeps `TopPerDevice` rows a device and pushes the smallest into `other`, and
  all its rows in one bucket are held to the key cap plus one, so a flood of
  made-up MACs folds into zero rows; each distinct
  string is stored once in a table of at most four times the cap, which lets go
  of what the rings no longer hold; a minute that has closed has its map
  rebuilt at its exact size, and an hour or day that has closed, or is loaded
  closed, is packed (varint rows, its strings numbered in its own table),
  unchanged in content, and unpacked again before it takes more; a series is
  never longer than its ring; a loaded file is held to the loading store's
  bounds.
  (test: `TestKeysPastTheCapFoldIntoOther`, `TestAMinuteHoldsAtMostAThousandKeys`,
  `TestTopDomainsPerDeviceAreBounded`,
  `TestMarginalsAreBoundedInTotalUnderAFlood`, `TestStringsAreStoredOnce`,
  `TestTheInternTableIsBounded`, `TestClosingABucketCompactsWithoutChangingIt`,
  `TestAPackedBucketHoldsEverythingItsMapsHeld`, `TestSeriesIsBoundedAndRefusesNonsense`,
  `TestALoadedFileIsHeldToTheBoundsOfTheStoreThatLoadsIt`)
- **A ring forgets what it cannot hold, and counts it.** A reused slot never
  adds an old bucket to a new one. A delta whose hour has closed, which takes
  in every delta older than the rings, goes to `Late()`; `Dropped()` counts only
  a delta of a still-open hour that is older than the minutes reach (it is kept
  by the hours and days). A stamp more than a minute ahead of the clock is
  counted now instead of turning the rings. A bucket closes at exactly its end
  plus a minute, for `Add` and both saves alike.
  (test: `TestOldBucketsFallOffTheRing`, `TestALateDeltaForAClosedHourIsCountedAsLate`,
  `TestADeltaFromTheFutureLandsInTheNewestBucket`, `TestABucketClosesAMinuteAfterItEnds`)
- **For each app of a device the console knows where it went and how each
  domain was named**: the organisation marginal is keyed by app, country and
  network with its organisation, read as organisations (`asn`) or as places
  (`place`, one row per country and network), and each domain row keeps the
  source of its newest name. Version 1 files still load, without app,
  country or source. (test: `TestPlacesOfAnAppCarryCountryAndOrganisation`,
  `TestDomainsKeepHowTheyWereNamed`, `TestVersion1FilesStillLoad`,
  `TestADeltaSaysHowItsFlowWasNamed`)
- **Flash is written once per closed hour and once per closed day**, and an
  hour at most once more at a graceful stop. A bucket closes a minute after it
  ends, is written to its own file by rename, and its final file is never
  rewritten, by either save; a stop writes the hours still filling, marked
  open, a restart keeps filling them, and they are written once more, final,
  when they close. An open file the store has not read is merged into RAM
  before it is written over, never lost. The open day is never written: a
  start rebuilds it from its hours. Files the rings no longer reach are
  deleted. Callers serialise the two saves.
  (test: `TestOnlyClosedBucketsAreWrittenAndEachOnce`, `TestFilesPastRetentionAreDeleted`,
  `TestAShutdownMidHourLosesNothing`, `TestALoadedOpenHourIsNotMistakenForClosed`,
  `TestSaveOpenNeverRewritesAFinalFile`, `TestAnUnloadedOpenHourIsMergedNotOverwritten`)
  (@measured `scripts/forge.sh go test -tags heavyprofile -run TestHeavyProfile -v ./internal/rollup/`
  2026-11-20 on forge, 30 busy devices: 3406 KB written a day, 100.9 MB of heap
  with every ring full and closed buckets compacted, over the 64 MB budget; the
  sizing is decided on the real house's cardinality)
- **The history store fits its memory budget**: under the heavy profile, with
  every ring full, its live heap stays under 24 MB (`NETRYX_HEAP_BUDGET_MB`).
  (gate: `scripts/memory-budget.sh`, run in CI by `scripts/gates-have-teeth.sh`;
  @measured `scripts/forge.sh sh scripts/memory-budget.sh`
  2026-11-23 on forge: 17.9 MB with closed hours and days packed, against
  100.9 MB when they were maps, 3406 KB written a day, unchanged; the budget
  is 24 MB, under the 64 MB of resident memory set for a 256 MB router. The
  price is on reads: on forge the heaviest, the top networks over 7 days,
  takes 69 ms against 57 ms, the top domains over 7 days 26 ms against 20)
- **History survives a restart, and one bad file never empties the store.** A
  damaged, misnamed, other-version or later-than-the-clock file is skipped and
  named, and every other file loads; a day is read from its own file only if
  that file is final, otherwise its hours rebuild it, so a power cut after a
  restart loses no part of the day. Files set aside as later than the clock
  load on a later `LoadDir` once the clock has passed them, and every file
  reaches RAM at most once, by a load or a save.
  (test: `TestHistorySurvivesARestart`, `TestOneCorruptFileDoesNotEmptyTheStore`,
  `TestAPowerCutAfterARestartLosesNoPartOfTheDay`, `TestAFileFromTheFutureIsNotLoaded`,
  `TestFilesSkippedBeforeTheClockWasSetAreLoadedLater`, `TestASecondLoadDirAddsNothingTwice`)
- **A restart never reads as a quiet house, nor as a fast one.** Minutes are
  not saved, so they answer only from the store's first delta on, whatever
  older stamps arrive; before that the hours do, at an hour's step.
  (test: `TestAfterARestartMinuteQuestionsAreAnsweredFromHours`,
  `TestTheMinutesStartWhenTheStoreDoes`, `TestARestartStillAnswersTheLastHourInMinutes`)
