# The promise about the console's writes

- **Every change carries the session's token and none is repeated after a
  401.** A write sends `X-Netryx-CSRF`; a 401 from any route shows the login and
  the person presses the button again. (test: `a write carries the session's token and a JSON body`,
  `a 401 sends the page to the login and the write is not retried` in `web/src/api.test.ts`)
- **After a login the console returns to the screen the 401 interrupted**, and
  only to a place on its own page. (test: `after a 401 the login returns to the screen it interrupted`
  in `web/src/rules.test.ts`)
- **A rule reads as what, who and when, and says why it is not working.**
  (test: `a rule reads as what, who and when`, `a rule's state says why it is not working`)
- **Write controls are drawn only for a session that may write**, and the page
  says so when rpcd is down. (not enforced by a test: shown in the lab,
  `no-rpc-desk.png`)
