# Appendix: Validating Phone Numbers Without Ringing Them

A mystery-caller roster is only as good as its phone numbers. A
disconnected or wrong number inflates the “could not reach” denominator
and, if it is not distinguished from a *refusal*, biases the acceptance
rate. `mysterycall` validates phone numbers in three layers, cheapest
first, and this appendix is about the middle layer.

## Three layers, three questions

| Layer | Function | Question it answers | Touches the line? | Cost |
|----|----|----|----|----|
| Syntax | [`mysterycall_validate_phone()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_phone.md) | Is this a syntactically valid NANP number, and does its area code match the practice state? | No | Free, offline |
| **Live status** | **[`mysterycall_live_phone_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_live_phone_status.md)** | **Is this number currently connected, and is it mobile or landline?** | **No (passive carrier query)** | **Paid lookup** |
| Dialing | [`mysterycall_no_longer_in_service()`](https://mufflyt.github.io/mysterycall/reference/mystercall_no_longer_in_service.md) | Does an actual outbound call connect, ring out, or fail? | **Yes — it dials** | Paid call |

The syntactic layer is a filter: it is free, so run it first and never
pay to look up a number that is not even well-formed. The dialing layer
([`mysterycall_no_longer_in_service()`](https://mufflyt.github.io/mysterycall/reference/mystercall_no_longer_in_service.md),
via Twilio) is the ground truth, but it **places a real call** —
appropriate for a small confirmatory sample, not for scrubbing a whole
roster of physician offices you do not intend to disturb.

[`mysterycall_live_phone_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_live_phone_status.md)
sits between them. It asks a carrier database whether a number is
connected *without ringing the phone*, which makes it suitable for
validating publicly listed physician-office numbers at roster scale in
observational research.

## Why RealPhoneValidation, not Telesign

The two candidate vendors were evaluated against the needs of a
physician-office roster, where numbers are disproportionately **business
landlines, VoIP, and centralized medical-office phone systems** rather
than mobile numbers.

| Capability | Telesign Live Status | RealPhoneValidation Turbo V3 |
|----|----|----|
| US mobile numbers | Supported | Supported |
| US business landlines | Unconfirmed | Advertised as supported |
| US VoIP numbers | Unconfirmed for live status | Supported |
| Connected / disconnected status | Yes, where covered | Yes |
| Business subscriber identification | Unconfirmed | When available |

Telesign’s Phone ID Live Status supports mobile numbers in most
countries, but landline coverage is limited to certain markets and
comprehensive US *business* landline coverage is not publicly confirmed;
it also requires a full-service account. RealPhoneValidation explicitly
documents US landline and VoIP coverage, which is why the wrapper
targets its Turbo API. The published coverage claims above were verified
against vendor documentation; neither vendor provided direct written
confirmation, so the pre-purchase checklist below still applies.

## What to confirm before purchasing

Treat the first production run as the end of a short, evidence-based
pilot — not the start of due diligence. Before committing money, obtain:

1.  Written confirmation that validating **publicly listed business
    telephone numbers for academic research** is permitted under the
    vendor’s terms.
2.  Confirmation that validation **does not ring the telephone**.
3.  Coverage for traditional landlines, VoIP, and centralized
    medical-office phone systems — not only mobile numbers.
4.  A free trial of ~100 numbers.
5.  Clarification of whether **inconclusive lookups incur charges**.

**Recommended pilot.** Run the trial against known-working and
known-disconnected numbers drawn from previous mystery-caller studies.
That gives an independent read on accuracy — and on how inconclusive
results are billed — before any spend.

## The status contract

[`mysterycall_live_phone_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_live_phone_status.md)
is vectorized over a character vector of phone strings. It reduces each
to 10 US digits, skips the API for anything that is not a valid 10-digit
US number, and returns one row per input:

``` r

res <- mysterycall_live_phone_status(
  c("(303) 555-1212", "212-555-1234", "CALL-NOW", NA),
  token = Sys.getenv("REALPHONEVALIDATION_TOKEN")
)
res
```

| Column | Meaning |
|----|----|
| `phone` | The original input string. |
| `phone_clean` | The 10-digit number sent to the API, or `NA` if it could not be reduced to 10 US digits (and was therefore never sent). |
| `rpv_status` | Raw status from RPV (e.g. `"connected"`, `"disconnected-75"`, `"unreachable"`), `"invalid_format"` for numbers never sent, or `"api_error"` on an HTTP/parse failure. |
| `rpv_connected` | `TRUE` when `rpv_status` begins with `"connected"`, `FALSE` when it begins with `"disconnected"`, and `NA` for every other (inconclusive, invalid, or error) outcome. |
| `rpv_line_type` | `"mobile"` (RPV `iscell = "Y"`), `"landline"` (`iscell = "N"`; a VoIP line may report as either), or `NA`. |
| `rpv_carrier` | Carrier name reported by RPV, or `NA`. |
| `rpv_error` | RPV error text or an HTTP status description when the lookup failed; otherwise `NA`. |

### Inconclusive is not disconnected

Statuses such as `"unreachable"`, `"busy"`, and `"unknown"` map
`rpv_connected` to `NA`, **not** `FALSE`. An inconclusive lookup is
evidence of nothing, the same principle the entity-agreement primitives
apply to missing fields: do not let “we could not tell” masquerade as
“it does not work.” Because RPV may bill for inconclusive lookups, the
function preserves the raw `rpv_status` and never silently retries, so a
billed-but-inconclusive result stays auditable.

## Credentials and endpoint

Supply the token via the `token` argument or the
`REALPHONEVALIDATION_TOKEN` environment variable; it is never written to
disk or logged. The Turbo endpoint is exposed as `base_url` because the
exact path can change between RPV product tiers — confirm it against
your account documentation during the pilot and override if needed.

``` r

# A polite, rate-limited scrub of a roster column, syntax-filtered first.
library(dplyr)

# 1. Keep only syntactically valid numbers (free, offline).
scrubbed <- roster |>
  filter(mysterycall_validate_phone(phone)$phone_e164_valid)

# 2. Look up live status for the survivors (paid; pause to respect rate limits).
status <- mysterycall_live_phone_status(scrubbed$phone, pause = 0.2)

# 3. Attach the status columns back to the roster.
scrubbed <- cbind(
  scrubbed,
  status[c("rpv_status", "rpv_connected", "rpv_line_type")]
)
```

## How the three functions relate

Run them cheapest-first and let each layer narrow the work of the next:

1.  [`mysterycall_validate_phone()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_phone.md)
    removes malformed numbers for free.
2.  [`mysterycall_live_phone_status()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_live_phone_status.md)
    flags the disconnected ones with a passive, non-ringing carrier
    query — the roster-scale layer.
3.  [`mysterycall_no_longer_in_service()`](https://mufflyt.github.io/mysterycall/reference/mystercall_no_longer_in_service.md)
    places a confirming call on a small sample where live status was
    inconclusive or where dialing ground truth is required.

No layer rings the phone except the last, and the last is meant for a
sample, not the whole roster.
