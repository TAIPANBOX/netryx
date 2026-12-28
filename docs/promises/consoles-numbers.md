# The promise about the console's numbers

- **A byte is counted once.** A delta is the counter minus the last one seen;
  a dump that races a Destroy, a second Destroy, and a flow first met in a
  dump add nothing that was already counted.
  (test: `TestCountersNeverCountTwice`, `TestADumpThatRacesADestroyDoesNotBringTheFlowBack`,
  `TestADestroyForAnUnseenFlowCountsItWholeOnce`, `TestAFlowFirstSeenInADumpCountsFromThere`)
- **A byte is never lost to waiting for a name.** Bytes held before a flow is
  named come out when it is named, when the wait ends, when it is destroyed,
  and when the table pushes it out. (test: `TestDeltasWaitForTheName`,
  `TestHeldBytesAreNotLostWhenAFlowEndsUnnamed`, `TestTheLiveTableIsBounded`)
- **Bytes a pushed-out flow moves while out of the table are lost, and
  counted as lost.** A full table evicts the least recently moving flow in
  constant time and journals it as evicted; if it returns in a dump it is
  counted from there, and the gap goes to `LostBytes()`, never to a delta.
  (test: `TestEvictionIsConstantTime`, `TestAnEvictedFlowIsMarkedInTheJournal`,
  `TestAnEvictedFlowThatReturnsIsCountedFromWhereItCameBack`,
  `TestADestroyForAnEvictedFlowAddsOnlyToLost`)
- **A reused key is a new flow**, named afresh and counted as a flow of its
  own, whether a NEW says so, a later dump still holds it, or its counter
  falls. (test: `TestAKeyReusedAfterDestroyIsANewFlow`,
  `TestAFinishedKeyBackInALaterDumpIsANewFlow`, `TestAFlowUnderAReusedIDIsNamedAfresh`)
- **Up is what the device sent**, whichever side opened the flow.
  (test: `TestAnInboundFlowIsCountedFromTheDevicesSide`)
- **Every flow is counted once**, even one that moved nothing.
  (test: `TestAFlowThatMovedNothingIsStillCountedOnce`)
- **Loopback is no flow**: a connection with either end on 127.0.0.0/8 or
  ::1 never reaches the rollup, a rate or the journal, so the console's own
  tunnel is not a client. Nor is one with an unspecified, limited broadcast or
  multicast end (a DHCP discover, mDNS): it has no device, and is no row.
  (test: `TestLoopbackIsNotTraffic`, `TestTheConsoleTunnelIsNotAClient`,
  `TestBroadcastAndMulticastAreNotTraffic`)
- **Traffic with both ends at home is LAN, not WAN**: it carries the country
  `LAN`, no organisation and no address lookup, and keeps its app; the WAN
  chart and the countries leave it out, a device's own views keep it.
  (test: `TestALocalFlowIsMarkedLAN`, `TestLocalTrafficIsNotWAN`, `TestLANIsNotACountry`)
- **A dump row is a reading, never a NEW**: the kernel answers a dump with
  CT_NEW messages, and the table reads every dump row as an update, so a live
  flow is named, placed and given its app as soon as it can be, not when it
  ends. (test: `TestALiveFlowCarriesItsNameAppAndCountry`)
- **Bytes belong to the device that held the address while they moved.** A
  flow's device is asked again while it is live and unknown, so bytes and
  live rows land on the hardware address as soon as the resolver knows it;
  nothing filed is translated later, and a finished flow's journal row keeps
  what was known when it ended, so an address given to another device never
  takes the old traffic. (test: `TestARateFollowsAnAddressLearnedLater`,
  `TestBytesAreFiledUnderTheDeviceThatMovedThem`, `TestAFinishedFlowIsNotGivenToTheAddressesNextOwner`)
- **A flow's rate is its own**: the bytes it moved since its own previous
  sample over the time between the two, so a flow that opened inside an
  interval is not diluted by the part it did not exist for; a flow first met,
  one that moved nothing and one that ended have rate 0.
  (test: `TestAFlowKnowsItsCurrentRate`)
- **The live ring is bounded**: one point per Sync per device with live
  flows and a known MAC (an address nobody has named gets no ring, so a flood
  of them cannot push out the device being watched), its rate per app (a flow
  waiting for its name under `unknown`), at most 150 points, each saying its
  step; at most 512 devices, the one live longest ago going first; a device
  with no live flow for 5 minutes is let go; the router and loopback are no
  device, and flows' `RouterKey` is the collector's. A point is a list of at
  most 8 apps, the busiest, the rest folded into `other` with no rate lost,
  so a full ring is at most 34864 bytes (`maxRingBytes`, counted from the
  types' sizes; app ids are the catalog's shared strings) and 512 of them at
  most 17.0 MiB. The live view reads one device under one spelling of its MAC
  for its flows, ring and rate, never the whole table, answers a known MAC
  only, with at most 50 connections, busiest first, and reports each poll.
  (test: `TestTheLiveRingKeepsFiveMinutesPerDevice`, `TestTheLiveRingIsBoundedInDevices`,
  `TestOnlyKnownDevicesGetALiveRing`, `TestAFloodOfUnknownAddressesCannotEvictAWatchedDevice`,
  `TestALivePointIsBoundedInBytes`, `TestLiveOfIsOneDevicesFlows`,
  `TestTheFlowTableAndTheCollectorNameTheRouterAlike`,
  `TestTheLiveViewIsBounded`, `TestTheLiveViewShowsAppsConnectionsAndPlaces`,
  `TestTheLiveViewReadsOneDeviceByOneKey`, `TestALivePollIsReported`)
