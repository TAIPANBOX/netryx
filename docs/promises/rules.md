# The promise about rules

- **Rules outlive the process.** The ruleset is one nft table that the init
  script and a stop never delete, and the address sets apps and countries
  learned are saved and loaded again at boot.
  (test: `TestTheScriptNeverDeletesTheTable`, `TestSetsAreSavedAndLoadedAtBoot`)
- **One transaction or none.** A reload is applied as a single nft
  transaction; a ruleset the kernel refuses leaves the previous one in force
  and the answer says so. (test: `TestReloadAppliesOneTransactionAndKeepsThePreviousOnFailure`,
  `TestARuleNftRefusedStillSaysSoInTheAnswer`)
- **A wrong rule is inactive with its reason, and the others apply.**
  (test: `TestABadRuleIsInactiveWithItsReasonAndTheRestApply`,
  `TestAMalformedAgentRuleShowsItsReasonInCtl`)
- **A country rule is never lifted by an allowance**, and an allowance lifts
  only the rule it names, for at most four hours. A client with no ethernet
  address (WireGuard, a routed link) stays matched by a rule for everyone.
  (test: `TestOrderPutsCountriesBeforeAllowances`, `TestAnAllowanceLiftsOnlyTheRuleItNames`,
  `TestAnAllowanceLongerThanFourHoursIsDropped`,
  `TestAWhoAllRuleWithAnAllowanceStillMatchesWithoutAnEtherCondition`)
- **A window belongs to the day it starts**, hours in UTC and days in the
  kernel's frame, recompiled when the clock, the zone or DST moves.
  (test: `TestAWindowAcrossMidnightBelongsToTheDayItStarts`, `TestDaysWithoutAWindowAreWholeLocalDays`,
  `TestAClockJumpRecompiles`, `TestADSTTransitionRecompiles`)
- **A cut selects by the device's hardware address** and only that device's
  own flows; the router's own connections are never cut, nor a connection
  whose far end is at home. A handshake is the device its frame came from,
  the shared answer only when the copy carries no hardware address. A flow
  the flow table has not placed yet (unnamed and inside its 10 s name wait)
  takes its remote address's country from the address table, so a country
  rule cuts it at the write, not a tick later.
  (test: `TestCutIsOnlyForTheDevicesOwnFlows`, `TestACountryRuleCutsAFlowNotYetPlacedAtTheWrite`, `TestCutEndsOneConnectionByTheSideTheDeviceIsOn`,
  `TestTheRoutersOwnHandshakeIsNeverCut`, `TestAWindowOpeningCutsWhatItNowCovers`,
  `TestANamedHandshakeToAHomeAddressIsNotCut`, `TestAHandshakeIsTheDeviceItsFrameCameFrom`)
- **A cut connection stays cut, and only that connection.** conntrack picks
  a cut connection up again on its next packet (tcp_loose), on the same
  port, so a cut by an app or category rule puts the device's hardware
  address, the remote address, the protocol (TCP or UDP only) and the
  device's own port into that rule's 10-minute set (`cut_<id>_v4/_v6`, 1024
  entries), and the rule's lines reject that flow; a new connection to the same shared front takes the
  normal path, and a device without a hardware address adds no entry. An
  allowance or the rule's window lifts it with the rule, and a change of
  what the rule blocks empties it. A cut by the console's button puts the
  same key into the owner's set (`cut_v4/_v6`, no rule's, declared by every
  ruleset and the boot copy, never pruned) before the entry is deleted, in
  its own nft transaction, so the reborn flow meets the reject (measured on
  the router with offloading off, `docs/flint2-measured.md` section 8; under
  offloading the hold is the same set, held by
  `TestAButtonCutStaysCut` and by the rule cut's measurement in section 2);
  its lines sit after the country and DoT lines and before the
  blanket allowance's return and every rule's own allowance chain
  (test: `TestTheOwnersCutsComeBeforeEveryAllowance`). A button cut netryx
  could not hold (nft refused the element, the set is full at 1024, no
  ruleset applied yet, no hardware address) is still deleted, and the answer
  says `held: false` with the reason, which the page shows in place of
  "Cut." (test: `TestACutThatIsNotHeldSaysSo`, `TestACutThatCannotBeMadeIsNotHeld`, `TestACutAnswerSaysWhetherItIsHeld`;
  the page: "a cut the router could not hold says so" in `web/src/live.test.ts`).
  For a flow the device answers (a forwarded port, the device the server),
  the device's own port is the service port, so the key keeps that remote
  address from that service port of the device, from any of its ports, for
  10 minutes; other remote addresses still reach it.
  (test: `TestACutKeepsTheDeviceFromThatAddressForTenMinutes`, `TestACutPairIsTheRebornFlowOnly`,
  `TestACutEntryIsOneFlowByProtocolAndPort`,
  `TestAChangedAppRuleEmptiesItsCutSet`, `TestAButtonCutStaysCut`,
  `TestTheCutButtonKeepsTheFlowCut`)
  (@measured the keep-alive script inlined in `docs/stage2-measured.md`
  section 4, netryx-lab
  2026-11-21: before, the entry came back after every cut and every request
  got 200; after, it never came back and the phone got 000 while the laptop
  got 200; with the port in the key, a new connection of the phone to
  facebook on the same front address was answered, 404)
- **A missing data file never opens a block.** A rule that needs the address
  table or the app map this process lacks makes the apply a refusal: the
  kernel keeps its ruleset and sets, rules.nft is not rewritten, and the rule
  says which file is missing. (test: `TestAMissingDataFileNeverOpensWhatWasBlocked`,
  `TestACountryRuleWithoutTheAddressTableSaysWhy`)
  (@measured US rule for the fakehouse tv, address table moved away and
  netryx restarted in netryx-lab, 2026-11-21: tv still 000, the 4 cc_us
  lines and the set kept, ctl `applied:false` with the reason)
- **An apply the router cannot hold is refused before nft runs.** An apply
  that loads new country sets is counted first: nft over the ruleset the
  kernel holds and the script (22 bytes a byte, 16 on x86-64), the new sets at
  7, against MemAvailable with 64 MiB kept free. If it would not fit, nft is
  not run, the kernel keeps its ruleset, rules.nft is not rewritten, and the
  rule says "too little memory" with the figures. A change that loads no
  country set (a delete, an app rule) is never held back, so a starved router
  can always shed rules, and a router whose memory cannot be read applies as
  before. A restarted process loads every country set again; when that does
  not fit, the sets the kernel holds are kept as they are, the rules apply,
  and the log says so; such a rule is applied with a note that its ranges
  were kept, the sets are loaded again at the next retry once the memory is
  there, and a kept country never holds the other rules back. A refusal clears once the memory is there, and the
  tick logs a refusal that holds once. (test: `TestAnApplyThatWouldNotFitIsRefusedBeforeNft`,
  `TestARestartWithoutTheMemoryKeepsTheKernelsCountrySets`, `TestARefusalClearsOnceTheMemoryIsThere`,
  `TestARefusalIsLoggedOnceWhileItHolds`, `TestTheLineIsDrawnAtTheCountedNeed`,
  `TestAnAppRuleIsNotHeldBackOnAStarvedRouter`, `TestTheRoutersMeminfoIsRead`,
  `TestAKeptCountryRuleSaysItsRangesAreFromBefore`, `TestKeptCountrySetsAreFilledOnceTheMemoryIsThere`,
  `TestAStaleCountryNeverHoldsTheRestBack`, `TestARulesNoteReachesThePage`;
  the page: "a rule enforced with ranges kept from before says so beside its state" in `web/src/rules.test.ts`,
  `TestAnApplyThatFitsGoesAhead`, `TestAChangeThatAddsNoCountrySetIsNotHeldBack`,
  `TestTheApplyNeedIsCountedFromTheKernelsRulesAndTheScript`,
  `TestTheMarginIsKeptOnBothSidesOfTheLine`, `TestTheRulesHeldAtStartAreReadFromRulesNft`,
  `TestUnreadableMemoryDoesNotHoldTheRulesBack`, `TestMemAvailableIsReadFromMeminfo`)
  (@measured a 512MiB clone of nxlab-golden with r9 from this tree,
  2026-11-26: of the four every-country writes the third and fourth were
  refused with the figures and no OOM kill, where r7 had nft killed;
  docs/small-router-memory-measured.md)
- **A rule held only by names says when names cannot be seen**: with the
  capture or passive DNS off, or forward mode under flow offloading, an app
  or category rule whose apps have no organisation ranges is not applied and
  says so, naming each cause there is (capture off, passive_dns off, forward
  mode under flow offloading) with what to do about it. fw4's offload setting is read again at every reload and engine
  tick, so offloading turned on or off under the running service shows on
  the rule within one tick (15 s). (test: `TestAnAppRuleSaysItCannotSeeNamesWhenBlind`,
  `TestNamesAreSeenOnlyWithCaptureAndPassiveDNS`, `TestTheEngineLooksAgainWhetherNamesCanBeSeen`,
  `TestTheOffloadSettingIsReadAgain`, `TestTheBlindReasonNamesItsCause`)
- **An ended rule takes no place.** A rule whose until has passed counts
  toward none of the 200 and is deleted with the next write, as an ended
  allowance is. (test: `TestRulesPastTheirEndDoNotCountTowardTheLimit`,
  `TestRulesPastTheirEndAreCleanedAndNotCounted`)
- **Every rule lists its live allowances**: whose, until when, and whether
  the agent or the owner gave it, from what is in force, never from a
  config the apply refused; the page shows them on the rule and the device.
  (test: `TestStateListsTheLiveAllowancesOfEachRule`, `TestListedAllowancesAreTheOnesInForce`,
  `TestRulesListTheirLiveAllowances`;
  the page: "a rule's live allowances say until when and whose" in `web/src/rules.test.ts`)
- **A console write never races the agent's rollback**: while openwrt-mcp
  holds an unconfirmed apply of netryx, or its record cannot be read or
  parsed, a write answers 409; labels.json is
  never rewritten by a write, a UCI name only shadows it.
  (test: `TestAPendingAgentApplyHoldsTheWrite`, `TestAWriteWaitsWhileTheAgentsApplyIsPending`,
  `TestADevicePutLeavesLabelsJsonAlone`)
- **The config is read as libuci reads it**: a backslash outside single
  quotes takes the next character, so an apostrophe written as `'\''` does not
  stop the rules. (test: `TestParseReadsBackslashesAsLibuciDoes`)
- **App sets learn only from the router's own resolver**; a device's forged
  answer or name adds nothing. (test: `TestOnlyTheRoutersOwnAnswersAreTold`,
  `TestANamedHandshakeAddsOnlyWhatAnAnswerOrTheOrgVouchesFor`,
  `TestAnAnswerForAHouseOrSharedAddressFillsNothing`)
- **The agent and the console write the same UCI**, and the owner's writes
  never land in the agent's sections. (test: `TestARuleWrittenThroughTheAPIIsTheBatchTheAgentWouldWrite`,
  `TestTheOwnersWritesNeverLandInAgentSections`, `TestAgentDeviceAndGroupSectionsAreIgnored`)
- **The enforcement itself on a router** (a country stops a real connection, a
  window edge turns a rule on during a run, a rule survives a kill and a
  reboot): not enforced by a test, measured in the VM, see
  `docs/stage2-measured.md` and the live run of stage 2a. It was measured
  again on the Flint 2 (GL-MT6000, OpenWrt 25.12.6) with flow offloading off,
  with the software flowtable, and with the hardware flowtable setting on
  (Wi-Fi flows forwarded by the CPU, WED off, so no flow reached the PPE),
  with Wi-Fi clients and through one reboot, see
  `docs/flint2-measured.md` sections 2 to 4 and 8.
