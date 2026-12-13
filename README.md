# RedSentinel 🛡️

**Kali Linux Bash toolkit for authorized red-team engagement readiness and security evidence.**

[![CI](https://img.shields.io/badge/CI-GitHub_Actions-blue)](#continuous-integration) ![Shell](https://img.shields.io/badge/shell-Bash-green) ![License](https://img.shields.io/badge/license-MIT-green)

RedSentinel focuses on the often-neglected parts of professional pentests: agreed scope, environment readiness, read-only configuration auditing, low-impact header review of test apps, and reproducible reports. It deliberately **does not** exploit systems, evade defenses, scan arbitrary hosts, or perform credential attacks.


## Installation

Requirements: Linux/Kali, Bash 4+, GNU coreutils, findutils, diffutils, grep and curl for HTTP inspection. Tests also use Python 3 and ShellCheck.

```bash
git clone https://github.com/Sadullayev-S/RedSentinel.git
cd RedSentinel
chmod +x redsentinel.sh
./redsentinel.sh doctor
```

## Examples

```bash
./redsentinel.sh --help
./redsentinel.sh doctor --json
./redsentinel.sh scope --file examples/scope.txt --output ./results
./redsentinel.sh audit --path ./examples --output ./results
./redsentinel.sh headers --url http://localhost:8080 --output ./results
./redsentinel.sh report --input ./results --output ./results/engagement.md
bash tests/smoke.sh
bash tests/regression.sh
python3 tests/headers.py
```

`headers` accepts only localhost and 127.0.0.1. It does not follow redirects. Tests should be run on controlled labs only.

## Modules

| Module | Purpose | Output |
|---|---|---|
| `doctor` | Tool prerequisites | CLI / JSON |
| `scope` | Validate permitted scope format | TXT + Markdown |
| `audit` | Read-only local filename and permission hygiene | Markdown + [JSON](docs/audit.schema.json) |
| `headers` | Read-only HTTP HEAD request on lab host | Markdown |
| `report` | Compose evidence into engagement report | Markdown |
| `integrity` | Snapshot regular files | SHA-256 manifest |
| `verify` | Compare the complete snapshot | Exit status |

## Private audits and CI

```bash
./redsentinel.sh audit --path ./examples --output ./results --redact --fail-on-findings
```

The audit skips the output directory. Choose a separate private output directory per engagement. The JSON summary contains counts only. A file can count in both categories. Redaction replaces paths in the Markdown audit with sequential IDs. Scope lists still contain names and addresses. HTTP reports retain the origin and omit URL paths, query strings and header values. Review all evidence before sharing.

With `--fail-on-findings` the audit returns 1 after writing findings. Otherwise a complete audit returns 0. An incomplete traversal fails before publishing results. Always check exit status before using existing reports.

Scope accepts one ASCII hostname, IPv4 address or IPv4/prefix per line. Use # for comments. Hostnames are lowercased and duplicates removed. Invalid entries or an empty list produce status 1. Valid entries are still written. Reports combine trusted local Markdown files and reject symlink inputs.

## Ethical use

Only use on systems you own or are explicitly authorized to assess. Scope files do **not** establish permission. Do not publish secrets or client-identifying details in generated reports. Treat findings as prompts for manual verification, not automatic vulnerability verdicts.

## Continuous integration

GitHub Actions runs `bash -n`, ShellCheck, and smoke tests on each pull request and push.

## Roadmap

- [x] JSON audit summary and schema
- [ ] Signed engagement manifest
- [ ] OWASP-aligned reporting templates
- [ ] Privacy-safe sanitization of artifacts
- [x] Expanded regression test suite

## Contributing

Please include a reproducible offline test. No exploit modules, credential theft, stealth or attack automation. See [SECURITY.md](SECURITY.md).

MIT licensed; see [LICENSE](LICENSE).

## Integrity snapshots

```bash
mkdir -p results
./redsentinel.sh integrity ./examples results/baseline.sha256
./redsentinel.sh verify ./examples results/baseline.sha256
```

Keep the unsigned baseline outside the inspected tree in a trusted writable directory. Existing baselines are never overwritten. Verification recomputes the sorted manifest and compares bytes without opening paths supplied by the manifest. Exit 0 indicates a match, 1 a difference (including added, removed or renamed files), and 2 a validation or comparison error. A difference can also mean the baseline changed.

Only regular files on the same filesystem are included. Permissions, symlinks and empty directories are excluded. Avoid concurrent changes. Run as an unprivileged user.

## 1.3 · Compare audits and share an offline dashboard

The following commands use Python 3.9+ with no third-party packages. Use summaries from the same directory and comparable conditions.

```bash
./redsentinel.sh audit --path examples --redact --output results/before
# Repeat after changes
./redsentinel.sh audit --path examples --redact --output results/after
old=results/before/local-audit.json
new=results/after/local-audit.json
./redsentinel.sh compare "$old" "$new" --json --fail-on-increase
./redsentinel.sh dashboard "$new" --before "$old" --output results/review.html
```

Omit --before for a single summary. Reports are in English and work offline. HTML contains counts and advice only. New HTML, key and tag files must have unused names. The comparison returns 1 with --fail-on-increase if either finding category grows, even when totals are unchanged. Counts cannot identify substitutions within a category. Malformed summaries or inputs over 16 KiB return 2.

## Authenticate a report or baseline

```bash
mkdir -p -m 700 "$HOME/.redsentinel"
key="$HOME/.redsentinel/review.key"
./redsentinel.sh keygen "$key"  # once
./redsentinel.sh seal results/review.html "$key" results/review.hmac
./redsentinel.sh verify-seal results/review.html "$key" results/review.hmac
```

HMAC-SHA256 covers the exact file bytes. Verification returns 0 for a match, 1 for a mismatch and 2 for input errors. Protect the 32-byte key separately, with owner-only permissions, outside the project and audit tree. Anyone with the key can authenticate new files. HMAC provides neither encryption nor public signatures. Check freshness separately to prevent replay of older valid pairs.

For reproducible fixtures set SOURCE_DATE_EPOCH to a Unix timestamp in seconds. Leave it unset for live evidence. Run the additional CLI tests with `python3 tests/evidence.py`. See [design references](docs/research.md).

### Literal directory names

Audit, report staging and integrity checks use NUL-terminated paths to preserve
tabs, glob characters and trailing newlines. Quote paths when invoking the CLI.
A failed traversal or rejected evidence input leaves the previous report in
place. Check the exit status before treating an existing report as current.
Each output is replaced individually, so a group of files is not transactional.
