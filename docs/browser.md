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

## Sign in (once, and again if the site signs the profile out)

1. Start a VNC server on the browser's display, with a one-off password:
   `docker exec -u chrome zoidberg-browser x11vnc -storepasswd <password> /tmp/vncpass`
   then
   `docker exec -d -u chrome zoidberg-browser x11vnc -display :99 -rfbport 5909 -rfbauth /tmp/vncpass -forever`
2. Find the container's address:
   `docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' zoidberg-browser`
3. From your workstation, tunnel to it over SSH and open a VNC viewer on
   `localhost:5909`: `ssh -L 5909:<address>:5909 <host>`.
4. Open the site in that Chrome and sign in. macOS Screen Sharing cannot share
   its clipboard with this server; to paste, run
   `pbpaste | ssh <host> 'docker exec -i -u chrome -e DISPLAY=:99 zoidberg-browser xclip -selection clipboard'`
   and use the right-click Paste menu in Chrome.
5. Stop the VNC server and clear the clipboard:
   `docker exec zoidberg-browser pkill -x x11vnc`,
   `docker exec zoidberg-browser pkill -x xclip`.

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
