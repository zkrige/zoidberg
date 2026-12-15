FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl gnupg xvfb x11vnc xclip socat novnc websockify dbus dbus-x11 upower fonts-liberation fonts-noto-color-emoji \
    && curl -fsSL https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor -o /usr/share/keyrings/google-chrome.gpg \
    && echo "deb [signed-by=/usr/share/keyrings/google-chrome.gpg] https://dl.google.com/linux/chrome/deb/ stable main" > /etc/apt/sources.list.d/google-chrome.list \
    && apt-get update && apt-get install -y --no-install-recommends google-chrome-stable \
    && rm -rf /var/lib/apt/lists/*
RUN useradd --uid 1000 --create-home chrome && mkdir -p /profile && chown chrome:chrome /profile
COPY dns-over-https.json /etc/opt/chrome/policies/managed/dns-over-https.json
COPY start.sh /usr/local/bin/start-browser
COPY run-chrome.sh /usr/local/bin/run-chrome
COPY start-viewer.sh /usr/local/bin/start-viewer
ENV DISPLAY=:99
EXPOSE 9223
CMD ["start-browser"]
