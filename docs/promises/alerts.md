# The promise about alerts

- **Each kind is told at most so often**: a new device once ever, a
  blocked-country try once per device and country a local day, an unusual
  upload once per device a day; at most 200 alerts kept, surviving a restart.
  (test: `TestEachKindOfAlertIsRateLimited`, `TestTheAlertStoreIsBounded`, `TestAlertsSurviveARestart`)
- **A try towards a blocked country is copied by the kernel**, rate limited,
  to the capture's log group on a line of its own before the reject, only
  while that alert is on and the capture reads; the collector hands it over
  and counts it as nothing else.
  (test: `TestACountryRuleLogsTriesOnlyWithAlertsOn`, `TestATryCopyIsHandedOverAndNotCounted`,
  `TestATryNamesTheDeviceAndTheCountry`, `TestTheRulesCopyTriesOnlyWhileTheCaptureReads`;
  measured docs/stage2c-measured.md section 4, and on the Flint 2,
  docs/flint2-measured.md sections 2 and 5)
- **An unusual upload is more than four times the week's hourly maximum and
  at least 200 MB in the hour that just closed**, for a device with a day of
  history. (test: `TestAnUnusualUploadNeedsFourTimesTheWeeksMaxAndTwoHundredMB`,
  `TestUnusualUploadsAreFoundInTheHistory`)
- **Telegram goes through Hermes's bot to the owner only**: Hermes's settings
  are read from `/etc/config/hermes`, where its package installs them
  (test: `TestTheBotIsReadFromTheFileThePackageInstalls`); the token is read
  from Hermes's `token_file` only when sending, refused if anyone but root can
  read it, never in an error or a log; only `sendMessage` is called, to
  `home_channel` or the single allowed user; at most 20 messages an hour.
  (test: `TestOnlySendMessageIsCalledWithTheOwnersChat`, `TestAnErrorNeverCarriesTheToken`,
  `TestATokenFileOthersCanReadDisablesTelegram`, `TestSeveralAllowedUsersNeedAHomeChannel`,
  `TestTelegramIsBoundedPerHour`;
  sent through the real test bot on the Flint 2, docs/flint2-measured.md section 5)
- **With the console chosen, the alerts say whether Hermes's bot was found**,
  so the owner knows what choosing Telegram would do.
  (test: `TestTheConsoleChannelSaysWhetherTheBotWasFound`)
- **An alert Telegram cannot take stays in the console with the reason**:
  sending runs on its own goroutine with a 10 s deadline, a failure is tried
  again after 10 minutes, three times; the serious kinds go first, a local
  refusal is not a try, new-device alerts are the first to go when the list
  is full, and an unchanged reason writes nothing to flash. (test: `TestWithoutHermesAlertsStayInTheConsole`,
  `TestAlertsAreDeliveredOrMarkedWithWhy`, `TestAFloodNeverBuriesTheSeriousAlerts`,
  `TestAnUnchangedReasonIsNotWrittenAgain`, `TestNewDevicesNeverPushOutTheSeriousAlerts`;
  the page: "Telegram's problem is shown beside the alerts" in `web/src/security.test.ts`)
- **Nothing is sent, and no upload alert is raised, before the owner's
  settings are read**: the delivery rounds and the hourly upload check wait
  until the engine has read the config once, so the defaults (channel
  telegram) never reach a configured bot. (test: `TestNoAlertIsSentBeforeTheSettingsAreRead`,
  `TestNoUploadAlertIsRaisedBeforeTheSettingsAreRead`, `TestTheAlertSettingsAreInForceOnlyOnceRead`)
