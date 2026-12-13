# Design references for 1.3

| Decision | Sources and limits |
|---|---|
| Keep exported counts separate from names and allow tamper checks | [OWASP logging](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html) and [key management](https://cheatsheetseries.owasp.org/cheatsheets/Key_Management_Cheat_Sheet.html). Local key files are suitable for trusted workstations. Organizations should use managed key storage. |
| Authenticate file bytes with HMAC-SHA256 and a 32-byte random key | [RFC 2104 §3](https://www.rfc-editor.org/rfc/rfc2104#section-3), [Python hmac](https://docs.python.org/3/library/hmac.html) and [hashlib](https://docs.python.org/3/library/hashlib.html). Compare tags with compare_digest. The shared key allows any holder to create tags. |
| Keep plain checksums separate from keyed verification | [GNU checksums](https://www.gnu.org/software/coreutils/manual/html_node/cksum-invocation.html). A baseline must be protected independently. |
| Limit JSON input and validate counter types | [Python JSON security guidance](https://docs.python.org/3/library/json.html). The 16 KiB limit is a project choice for small summaries. |
| Reproduce timestamps for fixtures | [SOURCE_DATE_EPOCH](https://reproducible-builds.org/docs/source-date-epoch/). Only use a fixed time for controlled builds and tests. |
| Pin checkout to a reviewed version reference | [GitHub Actions secure use](https://docs.github.com/en/actions/reference/security/secure-use). Update the full commit SHA when upgrading. |
| Use row and column headings and signed differences | [W3C table headers](https://www.w3.org/WAI/tutorials/tables/one-header/) and [use of color](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html). |
| Generate standalone HTML with no user strings, scripts or remote assets | [MDN meta policies](https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/meta/http-equiv) and [Python HTML escaping](https://docs.python.org/3/library/html.html). Only fixed labels and validated numbers enter the report. |
