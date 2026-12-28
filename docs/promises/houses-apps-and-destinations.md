# The promise about the house's apps and destinations

- **Apps lists what the house used, Destinations where it went**, over the
  period picked: each app with its category, bytes and share of the house,
  each country with its share of what left the house, the networks (country,
  AS, organisation) and the domains, and for each app or country how many
  clients and which three moved the most. The house's own traffic is not a
  destination; only hardware addresses count as clients. The lists stop at 100
  apps, 100 countries, 50 networks and 50 domains, a detail at 50 clients.
  (test: `TestTheHouseAppsListNamesTheClientsOfEachApp`, `TestTheHouseAppsCountOnlyClients`,
  `TestTheHouseAppsListIsBounded`, `TestTheHouseDestinationsLeaveTheHouseOut`)
- **One app or one country is its clients, places and traffic**: an app's
  clients, countries with networks, domains and series; a country's clients,
  apps, networks and series. An id that cannot be one is a 400, an app the
  catalog does not know and the period never saw a 404, and a country is two
  letters. (test: `TestAnAppDetailShowsItsClientsPlacesDomainsAndSeries`,
  `TestAnAppNobodyKnowsIs404AndAMalformedIdIs400`,
  `TestACountryDetailShowsItsClientsAppsAndNetworks`, `TestACountryCodeMustBeTwoLetters`)
- **The clients of every row come from one pass over the history**:
  `Pairs` answers for each app or country what `Top` would answer for it
  alone, so a list never reads the history once per row.
  (test: `TestPairsAgreeWithTopForEveryKey`, `TestPairsHonourTheFilter`,
  `TestPairsRefuseDimensionsKeysDoNotCarry`)
- **A row says which rules close it**: an app is closed by an app rule
  naming it or a category rule naming its category, a country by a country
  rule naming it; each tag says for whom when not everyone and its state when
  not in force, and leads to Rules. The block button stays until an enabled
  rule for everyone closes it: one device's or a group's rule, or one turned
  off or ended, does not. (the page: "an app's rules are the ones that name it
  or its category", "a country's rules are the country rules that name it",
  "only an enabled rule for everyone closes it for the house", "a rule's tag
  says for whom and in what state" in `web/src/house.test.ts`)
- **A row names clients before anything else**, and a row with no client
  names whose traffic it is (the router, addresses without a hardware
  address); a detail counts every client even when it lists the busiest 50.
  (test: `TestTheHouseAppsCountOnlyClients`, `TestARowWithoutClientsSaysWhoseTrafficItIs`,
  `TestAnAppDetailShowsItsClientsPlacesDomainsAndSeries`)
