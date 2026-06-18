# Dereferenced — custom-themed Remark42 comment server.
#
# Pinned to v1.16.1 (NOT :latest) on purpose: the production build emits
# obfuscated, hashed CSS class names (e.g. .F_A, .a_A, .Z_C) that change
# between releases. custom.css maps several of those exact hashes, so the
# tag here MUST match the version those hashes were audited against.
# On a version bump: re-audit the hashed-class rules in custom.css against
#   curl -sS https://comments.akshaymanglik.com/web/remark.css
# and update both this tag and custom.css together.
FROM umputun/remark42:v1.16.1

# Copy custom CSS overrides into the image.
COPY custom.css /tmp/custom.css

# Append our overrides to the end of Remark42's stylesheet so they win via
# the CSS cascade (later rules + !important on custom properties beat the
# built-in theme). The fonts in custom.css use @font-face (not @import) so
# they load correctly despite being appended mid-file.
RUN cat /tmp/custom.css >> /srv/web/remark.css && rm /tmp/custom.css

# Remark42 listens on 8080 inside the container.
EXPOSE 8080

# Liveness probe via Remark42's built-in /ping endpoint.
# The runtime base is umputun/baseimage:app (Alpine); curl is present and is
# what upstream's own healthcheck uses, so `curl --fail` is the verified,
# portable form here (--fail exits non-zero on HTTP >= 400 / connection
# failure, marking the container unhealthy when Remark42 is down). A BusyBox
# `wget -q -O-` fallback would also work, but curl is the confirmed-available
# tool in this image.
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD curl --fail --silent http://localhost:8080/ping || exit 1

# NOTE: intentionally NO `USER` directive. umputun/remark42's entrypoint
# starts as root so it can chown the /srv/var data volume, then drops
# privileges to APP_UID (default 1001) via su-exec before running the app.
# Adding a USER here would break that startup chown and the privilege drop.
