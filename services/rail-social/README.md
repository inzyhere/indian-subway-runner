# Optional account service

The Android project ships with guest play enabled and the service disabled. This is a single-process Node 24 implementation for testing. There are no live credentials in this repository. The checks use simulated provider replies.

## Local checks

```sh
node --test services/rail-social/server.test.mjs
```

## Enabling a test environment

1. Put the service behind an HTTPS reverse proxy on a dedicated host. Forward to the loopback listener. Keep the SQLite volume private and persistent. Disable access logs for sign-in links, callbacks, headers, POST bodies and backup contents. Set rate limits at the proxy as well. The application limits use the immediate peer address, so all proxied clients may share a limit.
2. Configure Facebook Login for the web application and register the exact HTTPS callback at `RUNNER_ORIGIN/callback`. Use an app and API version enabled for the environment. Set up the applicable privacy policy, provider removal callbacks, deletion process, review and test accounts before external distribution. See [Meta login versioning](https://developers.facebook.com/docs/graph-api/guides/versioning/) and [Meta developer setup](https://developers.facebook.com/docs/graph-api/get-started/).
3. Set the environment variables below in the server environment. Run `node services/rail-social/server.mjs`. Never put the secret in the APK, source tree, a URL or a Godot project setting.
4. In the Godot project, add a String setting `rail/social/origin` equal to the bare HTTPS origin. Enable Android Internet permission in the export preset and rebuild the test application. Leave both disabled for a guest-only build.
5. Test browser sign-in, cancellation, code expiry, switching to the background, signing out, friend approval, score submission and restore on two isolated test profiles. Retain a separate known-good backup before testing restore.

| Variable | Purpose |
| --- | --- |
| RUNNER_ORIGIN | Full HTTPS origin, with no path or trailing slash |
| META_APP_ID | Facebook application ID |
| META_APP_SECRET | Server-side application secret |
| META_GRAPH_VERSION | A supported version in the form vNN.0 |
| RUNNER_DB | Private SQLite file path |
| PORT | Loopback port, default 8787 |

## Data and limitations

The game opens an external browser. A short-lived browser cookie and state bind the callback to the browser. An eight-digit code and a separate one-use device value complete the session. The exchange requests the app-scoped provider ID. The service retains a derived account identifier and a random public friend code. It discards provider tokens after the ID lookup. Session tokens live only in memory and expire after an hour or on service restart.

Only user-initiated actions upload scores or save data. Each account can hold one backup with an edition identifier and a revision number. A stale revision or different edition cannot overwrite it. Restoring replaces the current local save after confirmation and validation. Account deletion removes scores, friend links and backup data from this service. Provider dashboard deletion callbacks, operational key management, independent review, abuse handling and a verified live provider test are still needed before public operation.

Scores are client-reported and suitable for casual use only. The daily board trusts the submitted score and checks its day and range. It is unsuitable for prizes. Friend requests use shared codes and never read a device address book.
