# Signed-in browser (opt-in)

Some sites a task needs cannot be reached headless. Google refuses sign-in from
an automated or headless browser ("This browser or app may not be secure"), and
Playwright's bundled browser starts every session with a throwaway profile. The
browser layer gives tasks a standard Google Chrome that a person signed in to
once, by hand, and that stays signed in.

## What runs

`docker/compose.browser.yml` adds a `browser` service built from
`docker/browser/`: Debian, Google Chrome stable from Google's apt repository,
Xvfb, a system and session D-Bus, and `socat`. `start.sh` prepares the system
bus and the X socket directory as root, clears Chrome's profile lock (the
container's hostname is fixed at `browser`, but a crash still leaves the lock),
then drops to the `chrome` user and runs `run-chrome.sh`. Chrome runs headful on
the Xvfb display, keeps its profile in the `chrome-profile` volume, and listens
for the DevTools protocol on 127.0.0.1:9222 only. `socat` forwards port 9223 to
it, so the zoidberg container reaches it over the compose network and nothing
is published on the host.

Chrome answers DevTools HTTP requests only when the `Host` header is an IP
address or `localhost`, so a client resolves `browser` to its address first and
connects to `http://<address>:9223` (Playwright: `chromium.connectOverCDP`).

Chrome resolves names over DNS-over-HTTPS (`dns-over-https.json`, a managed
policy). A host whose network DNS blocks advertising domains also blocks the
advertising consoles a task needs, such as the billing pages of an ads account;
the policy takes the browser alone past that filter and leaves every other
device on the network as it was.

`--no-sandbox` is needed because Docker's default seccomp profile blocks the
user namespaces Chrome's sandbox uses; Playwright runs its own browser in this
image the same way.

## Enable

Add the layer in the host's `.env`, then build and start only that service:

```
COMPOSE_FILE=docker-compose.yml:docker/compose.browser.yml
```

```
docker compose up -d --build browser
```

This does not recreate the zoidberg container. Later `self-update.sh` rebuilds
include the layer because compose reads `COMPOSE_FILE` itself.

## Sign in, and clear a site's human check

The browser carries a web viewer: `start-viewer.sh` runs `x11vnc` on the Xvfb
display (container loopback only, VNC password) and `websockify` serving noVNC
on port 6080. It starts only when `BROWSER_VNC_PASSWORD` is set in the host's
`.env` (VNC passwords are 8 characters at most). Compose publishes 6080 on the
host's loopback only; nothing listens on the LAN.

To reach it from a phone or laptop, put it on the private network the host is
already on. With Tailscale, on the host:

```
tailscale serve --bg --http=6080 http://127.0.0.1:6080
```

Then `http://<host's tailnet name>:6080/vnc.html?autoconnect=1&resize=scale`
opens the browser's screen in any web browser on the tailnet. Keep the full
link, with `&password=<password>` appended, in a file under `state/` so a task
can put it in its failure message; never commit it.

Use it to sign in to a site, or to clear a site's human check (a press-and-hold
or similar) that blocked a task. Then rerun the task. Chrome's right-click
Paste works for text pasted into noVNC's clipboard panel.

A site whose second factor is only a hardware security key or passkey cannot
be signed in this way: the key never reaches the remote display. Add a
code-based factor on that site first, or get its documents another way.

## Verify

From the zoidberg container,
`curl -s http://$(getent hosts browser | cut -d' ' -f1):9223/json/version`
prints Chrome's version, and a page the sign-in unlocks loads without a sign-in
screen when opened through `connectOverCDP`.

## Disable

Remove the layer from `COMPOSE_FILE` and run `docker compose rm -sf browser`.
The `chrome-profile` volume keeps the signed-in profile until it is removed
with `docker volume rm`.
