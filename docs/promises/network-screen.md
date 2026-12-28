# The promise about the Network screen

- **Network shows how the router is wired, and only reads it**: netifd's
  networks (loopback left out, the one with a default route marked as the
  internet) with sysfs counters, the house bridges' wired ports (radios are
  not ports) with link, speed and the hardware switch, the devices the
  inventory learned behind each port and access point, Wi-Fi radios and
  networks from `/etc/config/wireless` and hostapd, WireGuard from the
  network config and one `wg show all dump`, and the firewall's DNAT
  redirects. No name from a config is passed to a program.
  (test: `TestInterfacesAreReadFromNetifd`, `TestTheViewIsReadFromTheRouter`,
  `TestWirelessConfigNamesRadiosAndNetworks`, `TestPortForwardsAreTheFirewallsDNATRedirects`,
  `TestWgIsAskedOnceForEveryInterface`, `TestTheNetworkViewNamesTheDevicesBehindEachPortAndAccessPoint`)
- **No secret reaches the page**: a WireGuard private or preshared key and a
  Wi-Fi key are never read into the view, though `wg` prints the first two.
  (test: `TestWireGuardPeersCarryNamesHandshakesAndTrafficButNoSecret`, `TestTheNetworkViewNeverCarriesASecret`)
- **What the router lacks is said**: no Wi-Fi radio, Wi-Fi configured but no
  access point running, no WireGuard, no wg tool, no forwards, netifd not
  answering; a console without the source answers 503.
  (test: `TestWhatTheRouterLacksIsSaid`, `TestTheNetworkViewSaysWhatTheRouterLacks`,
  `TestWithoutANetworkSourceTheViewIsUnavailable`)
- **The router is asked at most every 5 s** however often the page polls,
  and one reading is bounded to 5 s, under its own deadline: viewers asking
  at once share one reading, one who leaves stops waiting and never leaves a
  cut-short reading in the cache. (test: `TestTheViewIsCachedForAFewSeconds`,
  `TestViewersShareOneRead`, `TestAReadIsNotCutShortByTheViewerLeaving`, `TestAWaitingViewerCanLeave`)
- **A config that cannot be read is said so**, never shown as a router
  without Wi-Fi, WireGuard or forwards; a `package` line reads as libuci
  reads it. (test: `TestAConfigThatCannotBeReadIsSaidSo`, `TestPackageLinesAreRead`)
- **The internet line is the configured WAN**, up or down, or another
  network with a default route; a tunnel's default route is not.
  (test: `TestTheWANIsTheConfiguredLineAndNotATunnel`)

- **The backup line's month is read from the daily files' closes**: the
  primary line is the configured WAN and every network on its device; a
  backup line is any other network holding a default route (never a tunnel)
  or a mobile modem's (qmi, mbim, ncm, modemmanager, 3g, directip, wwan) even
  while idle, one network per device. `GET /api/lines` gives each day what
  each carried, the close's counters less the close before, unknown when a
  close is missing or was not read at the close, the router was off for part
  of the day, or a counter fell; the days the backup carried at least 32 MiB
  (more than its checks move), all it carried, its share of what the lines
  carried on those days and its busiest day. Nothing new is written.
  (test: `TestTheBackupLinesAreTheOtherUplinksAndAModemEvenWhenIdle`, `TestCountersAreEachDaysCloseOverTheWindow`,
  `TestALineCarriesTheDifferenceOfTwoCloses`, `TestTheBackupLineSaysTheDaysItCarriedAndItsShare`,
  `TestTheLinesAreServedWithTheBackupFoundInTheView`; the page: `web/src/lines.test.ts`)
