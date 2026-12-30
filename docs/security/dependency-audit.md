# Dependency security gates

Run `pnpm audit --audit-level=high` after dependency changes. The root
`package.json` contains targeted overrides for source-map-js 1.2.2 and sharp
0.35.5, the first patched versions for their audit findings. Vitest 4.1.11
removes the vulnerable tinypool dependency and fixes the mocker advisory;
Vitest 3 has no patched release. Next.js and eslint-config-next stay aligned
at the patched 16.3.8 release.

## Temporary audit exception

Reviewed on 2026-10-15: [GHSA-vfj7-8cjw-p6xm](https://github.com/advisories/GHSA-vfj7-8cjw-p6xm)
(CVE-2026-93687) affects braces through 3.0.3. No fixed version is published
(the registry's patched range is `<0.0.0`). The dependency path is
`eslint-config-next > @next/eslint-plugin-next > fast-glob > micromatch > braces`;
the current upstream ESLint plugin still uses this chain.

The root `pnpm.auditConfig.ignoreGhsas` excludes only this advisory. Deeply
nested brace patterns can exhaust the stack; here the dependency is used by
development lint tooling. Remove the exception once a patched braces release
or an upstream dependency update removes the affected code. No other npm
advisories are ignored; the remaining moderate esbuild finding in drizzle-kit
does not fail the high-severity gate.

## Authentik image verification

The 2026.8.7 multi-architecture index digest was obtained from GHCR's manifest
endpoint and is shared by the config and tenant Compose file. It replaces
2026.8.5, whose Debian 13.7 base shipped libbrotli1 1.1.0-2+b7 (CRITICAL
CVE-2026-111497, fixed in 1.1.0-2+deb13u1). The 2026.8.7 image is Debian 13.8
and no longer includes libbrotli1. Trivy 0.76.2 on linux/amd64 found PyJWT
2.15.1 and anyio 4.14.2 in this image, so `.trivyignore` stays empty.
CVE-2026-102268 is absent. The CI-equivalent CRITICAL scan with
`--ignore-unfixed` passes; an unfixed libxml2 CVE (CVE-2026-6653) remains
excluded by that existing gate policy.

## Alpine musl (CVE-2026-162324)

Reviewed on 2026-12-30. musl before 1.2.7 is only fixed when the Alpine package
includes `CVE-2026-107891-2.patch`. The upstream `postgres:16-alpine` (Alpine
3.25, musl 1.2.6-r7), `node:22-alpine` (3.25, 1.2.6-r7) and `redis:7-alpine`
(3.22, 1.2.5-r13) images had not been rebuilt with it. Compose now builds them
through `infrastructure/docker/images/musl-patched.Dockerfile` from
digest-pinned bases. The build runs `apk upgrade musl musl-utils` and fails
unless musl meets the fixed revision for its Alpine branch (3.22 1.2.5-r14,
3.23 1.2.5-r25, 3.24 1.2.6-r5, 3.25 1.2.6-r9, taken from the aports
`*-stable` APKBUILDs). Alpine 3.21 has no fix and is rejected. Local builds
installed 1.2.6-r9 for postgres and node and 1.2.5-r14 for redis. The CI
`alpine-musl` job repeats this build. Once upstream images ship the patch, move
the base digests forward; the guard can stay.
