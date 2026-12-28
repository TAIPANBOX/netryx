# The promise about isolation

- **An isolated device reaches only the internet and the router's DNS
  (53, and 553 after a redirect), DHCP, NTP and IPv6 neighbour discovery.**
  The inet table drops the rest of what it sends to the router (chain
  `iso_in`) and to every house network (`iso_fwd`, from the networks
  `IsLocal` uses, the private ranges when they cannot be read, recompiled
  when they change); a bridge table `bridge netryx_iso` drops frames between
  it and any other device on the house bridges, where frames never reach the
  inet hooks. A bridge port's `isolated` flag is not used: it isolates a port
  only from other isolated ports (measured).
  (test: `TestAnIsolatedDeviceReachesOnlyTheRoutersServices`,
  `TestTheBridgeTableDropsFramesBetweenAnIsolatedDeviceAndTheHouse`,
  `TestTheRulesKeepIsolatedDevicesFromEveryHouseNetwork`, `TestAChangeOfTheHouseNetworksRecompiles`;
  measured docs/stage2c-measured.md sections 1 to 3, and on the Flint 2 with
  real Wi-Fi clients and the switch ports, docs/flint2-measured.md section 3)
- **Isolation is a security rule**: before every allowance, never lifted, in
  the boot copy, its chains always declared and flushed so turning it off
  removes it, the set bounded at 4096.
  (test: `TestIsolationComesBeforeEveryAllowance`, `TestIsolationIsInTheBootRules`,
  `TestNoIsolatedDeviceMeansNoIsolationLines`, `TestTheIsolatedSetIsBounded`)
- **The console says how far it reaches**: a Wi-Fi device is isolated from
  its SSID neighbours only when every wifi-iface of that SSID isolates clients
  (read from `/etc/config/wireless`); a wired device on a hardware switch port
  (one with a `phys_switch_id`) is said not to be isolated from its wired
  neighbours; several devices learned on one wired port (an unmanaged switch,
  a second access point) are said not to be isolated from each other.
  netryx never changes the Wi-Fi or the switch.
  (test: `TestAWiFiDeviceSaysWhetherItsSSIDIsolatesClients`,
  `TestAWiredDeviceOnAHardwareSwitchSaysWhatIsNotCovered`, `TestASoftwareBridgePortIsFullyIsolated`,
  `TestAPortOnAHardwareSwitchIsToldApart`, `TestTheAPISeesEachIsolatedOrHeldDevice`,
  `TestSeveralDevicesBehindOnePortAreSaidNotToBeIsolatedFromEachOther`, `TestTheAPICountsDevicesBehindOnePort`)
