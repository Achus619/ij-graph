# Baseline Blood toolchain (no AVX2)

The dev box for this project is an Intel i7-2600 (Sandy Bridge, 2011): AVX but
**no AVX2/BMI2**. Anomaly's official Linux x86-64 Blood releases are compiled
for x86-64-v3 (AVX2, Haswell 2013+), so the official binary cannot execute
there (`CPU ISA level is lower than required`).

Anomaly's own docs give the escape hatch: `BLOOD_CPU=x86-64` produces builds
without AVX2 (see `docs/windows-bootstrap.md` and `docs/blood-defaults.md` in
`anomalyco/blood`; their CLI tools are even released as `linux-x64-baseline`).
Blood is self-hosting, so building a baseline compiler requires *running* an
AVX2-capable Blood somewhere — a free GitHub Actions runner does it.

## What the workflow does

`.github/workflows/build-baseline-blood.yml` (manual trigger):

1. Runs in an `ubuntu:22.04` container (glibc 2.35, matching the target host).
2. Installs clang-19/lld-19 (same toolchain as the host).
3. Downloads and SHA-256-verifies the official Blood v0.0.25 archive as the
   seed compiler.
4. Clones `anomalyco/blood` at tag `v0.0.25`.
5. `BLOOD_CPU=x86-64 blood build blood.drive.main` → baseline `blood`.
6. The new compiler builds its own sealed `std-store` (self-consistent pair).
7. Packages an installer-compatible archive (`blood` + `std-store/` + `share/`
   + licenses) and publishes it as a Release asset for anonymous curl.

## Install on the host, once the tarball is available

```sh
curl -fsSLO <release-asset-base>/blood-0.0.25-linux-x86_64.tar.gz
curl -fsSLO <release-asset-base>/SHA256SUMS.txt
grep "  blood-0.0.25-linux-x86_64.tar.gz$" SHA256SUMS.txt | sha256sum -c -
sh /tmp/opencode/blood-install.sh --archive blood-0.0.25-linux-x86_64.tar.gz \
  --checksums SHA256SUMS.txt --version 0.0.25
export PATH="$HOME/.blood/bin:$PATH"
blood --version
```

## Host environment afterwards

- `PATH="$HOME/.blood/bin:$PATH"` for `blood`.
- `BLOOD_CPU=x86-64` for **native** builds and tests, so generated binaries
  run on Sandy Bridge (wasm targets ignore `BLOOD_CPU=x86-64`; only `generic`
  would drop wasm SIMD128, which we do not want).
- `clang-19`/`ld.lld-19` from apt on PATH (Blood drives them for codegen).

## Upstream

It may be worth asking Anomaly for an official `linux-x86_64-baseline`
compiler archive (their tools already ship that target); if it appears, this
bootstrap becomes unnecessary.
