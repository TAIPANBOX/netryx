# The promise to the household

- **Only the start of a connection is ever copied, and only when it can be
  named.** Selection is by signature, never by novelty: a TLS record opening a
  ClientHello, or a QUIC long header on 443.
  (test: `TestIngressCopiesHandshakesAndNotTraffic`)
  (@measured 2026-09-15: 9 packets and 2388 bytes of 6507 packets and 21.43 MB)
- **A flow's budget is refreshed, never recreated.** `add` leaves the timeout
  at the first packet's clock, so the entry dies under a live flow and the
  next packet opens a new budget, for ever.
  (test: same; @measured: `add` copied 32 packets of one flow, `update` 8)
- **Every set is bounded**, and so is every table this keeps in memory. The
  resolver's answers and the flows' own names are kept newest first: a repeat
  answer replaces the name, and the least recently answered goes first.
  (test: `TestTheTableCannotGrowWithoutLimit`, `TestOneFlowCannotSpendTheRoutersMemory`,
  `TestTheResolverMemoryKeepsTheNewestAnswers`, `TestTheFlowNameMemoryForgetsTheOldestFirst`)
- **Reading the resolver is a setting**, and turning it off removes both rules.
  (test: `TestTheResolverIsReadOnBothSides`)
- **The page fetches nothing from outside the router**, and a device's own name
  cannot bring markup onto it. `/` is the console page (the page itself is open
  so the login can be drawn; every API behind it needs a session), served with a CSP
  that allows only the router itself and lets no page frame it
  (`frame-ancestors 'none'`). (test: `TestUIHeadersForbidOutsideLoads`,
  `TestTheConsolePageAndItsAPIAreServed`; gate: `scripts/ui-offline.sh`; the
  old page, no longer served at `/`: `TestThePageEscapesWhatDevicesCallThemselvesAndFetchesNothing`)
