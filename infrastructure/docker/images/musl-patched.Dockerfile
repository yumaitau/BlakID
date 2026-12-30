# Rebuilds an upstream Alpine-based image with a patched musl libc.
#
# CVE-2026-162324 (incomplete fix for CVE-2026-107891): musl before 1.2.7 is
# only safe when the Alpine package carries CVE-2026-107891-2.patch. Upstream
# postgres/redis/node Alpine images still ship unpatched musl, so we upgrade it
# here and fail the build unless the installed revision is a known fixed one.
# Alpine 3.21 has no fixed package and is rejected.
#
# BASE_IMAGE must be pinned by digest in the compose file that builds this.
ARG BASE_IMAGE
FROM ${BASE_IMAGE}

RUN set -eu; \
    apk upgrade --no-cache musl musl-utils; \
    branch="$(cut -d. -f1,2 /etc/alpine-release)"; \
    case "$branch" in \
      3.22) min=1.2.5-r14 ;; \
      3.23) min=1.2.5-r25 ;; \
      3.24) min=1.2.6-r5 ;; \
      3.25) min=1.2.6-r9 ;; \
      *) echo "Alpine $branch has no known musl fix for CVE-2026-162324" >&2; exit 1 ;; \
    esac; \
    have="$(apk info -e -v musl | sed 's/^musl-//')"; \
    case "$(apk version -t "$have" "$min")" in \
      "<") echo "musl $have is vulnerable to CVE-2026-162324 (need >= $min)" >&2; exit 1 ;; \
    esac; \
    echo "musl $have on Alpine $branch (fixed >= $min)"
