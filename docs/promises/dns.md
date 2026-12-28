# The promise about DNS

- **Forced DNS sends the house's DNS to the router**, by the house-side
  interfaces only: a query to any address but the router's own is redirected
  to its resolver, and the router's own lookups are untouched. The chain
  `rules_dns` is declared and flushed on every apply, so turning it off
  removes it. (test: `TestForcedDNSRedirectsTheHouseAndSparesTheRouter`)
- **DoT (and DNS over QUIC on udp 853) is a security rule**, before every
  allowance. DoH and VPN are categories like any app's; `block_doh` is the
  implicit rule `f_doh`, and rule names starting with `f_` are kept for it.
  An `f_` rule sits with the security rules and no allowance lifts it. A DoH
  resolver's address is matched only on 443 and 853, so a device with 8.8.8.8
  written in it keeps plain DNS when forced DNS is off.
  (test: `TestDoTIsRejectedAsASecurityRule`, `TestBlockDoHIsAnImplicitRule`,
  `TestVPNPortsAndDoHAddressesShareTheRulesCounter`, `TestNamesStartingWithFAreKeptForFilters`,
  `TestNoAllowanceLiftsTheDoHFilter`, `TestBlockingDoHByAddressLeavesPlainDNSAlone`)
- **A filtered group is sent to the safe resolver only while it answers.** The
  safe resolver is netryx's own dnsmasq instance `dhcp.netryx_safe` on port
  553 (below 1024: only root can take it): netryx writes only that section,
  as uncommitted uci changes that the dnsmasq init reads (never a commit, so
  nothing reaches flash and nobody else's pending dhcp change, such as
  adblock-fast's, is committed with it), always with one
  `no-dhcp-interface` line per device it listens on (without it the instance
  takes the house's DHCP pools), restarts and stops only that instance, never
  the main resolver, answers no HTTPS or SVCB records there (their address
  hints would walk around the safe hosts), and is healthy only while its probe
  answers and every safe host has an address. Otherwise filtered devices keep
  the main resolver and the console says why. A reboot forgets the section,
  so rules.nft, loaded at boot, never redirects to it. The section never
  becomes the router's own resolver (`localuse 0`), keeps the house's names
  (`rebind_protection 0`, its upstream is the main resolver), sends every
  Google search domain to SafeSearch and answers iCloud Private Relay's names
  NXDOMAIN; while a device is sent there it also loses DoT and DoH (the
  implicit rule `f_dohf`). A dead probe writes the section again before the
  restart, since anyone's `uci revert dhcp` takes it away. The resolver is
  looked at by its own goroutine, each safe host lookup bounded to 3 s, so it
  never holds the engine's apply.
  (test: `TestSafeDNSWritesOnlyItsOwnSectionAndRestartsOnlyItsInstance`,
  `TestEveryGoogleSearchDomainIsSafe`, `TestPrivateRelayIsTurnedOff`,
  `TestFilteredDevicesCannotWalkAroundTheFilter`, `TestASectionRemovedByOthersIsWrittenAgain`,
  `TestTurningOffStopsAnInstanceThatNeverAnswered`, `TestTheSafeResolverNeverHoldsTheEngine`,
  `TestEachSafeHostLookupHasAShortDeadline`,
  `TestPendingDHCPChangesAreNotCommittedForSomeoneElse`, `TestTheBootRulesNeverSendToTheSafeResolver`,
  `TestADeadInstanceIsRestarted`, `TestWithoutSafeAddressesTheResolverIsNotHealthy`,
  `TestFilteredMembersGoToTheSafeResolverOnlyWhileItAnswers`, `TestTheFilteredResolverIsUsedOnlyWhileHealthy`;
  the inherited DHCP pool and the redirect measured in the VM, docs/stage2b-measured.md)
- **The safe resolver's answers name traffic like the main one's**: the
  capture copies answers from port 53 and 553 on the router's output hook, and
  believes them only by that rule's prefix. (test: `TestTheSafeResolversAnswersAreTold`)
- **The filters are the owner's.** Only the section named `filters` is read,
  so an agent's section cannot turn them off.
  (test: `TestTheAgentCannotWriteFilters`, `TestFiltersAreWrittenAsTheirOwnSection`)
- **adblock-fast is switched, never installed**: only a source's `enabled`
  (and adblock-fast's own `enabled` when a source is turned on), addressed by
  its place and refused when its url there changed or pending changes exist;
  its restart, which restarts the router's DNS, runs in the background and the
  console says so. (test: `TestAdblockSourcesAreReadAndSwitchedByPosition`, `TestAdblockWritesOnlyEnabledOnASource`)
