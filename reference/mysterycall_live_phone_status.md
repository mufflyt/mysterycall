# Look up live phone-line status via RealPhoneValidation (Turbo V3)

Queries the RealPhoneValidation (RPV) Turbo API for the carrier-level
live status of US telephone numbers. Unlike
[`mysterycall_no_longer_in_service()`](https://mufflyt.github.io/mysterycall/reference/mystercall_no_longer_in_service.md),
which places a short Twilio call, this lookup is a *passive carrier
query*: it does **not** ring the telephone, which makes it appropriate
for validating publicly listed physician-office numbers in observational
research without disturbing the practice.

## Usage

``` r
mysterycall_live_phone_status(
  phone,
  token = Sys.getenv("REALPHONEVALIDATION_TOKEN"),
  base_url = "https://api.realvalidation.com/rpvWebService/Turbo.php",
  pause = 0
)
```

## Arguments

- phone:

  Character vector of phone-number strings (NAs allowed). Common formats
  are accepted (`"(303) 555-1212"`, `"303-555-1212"`, bare 10 digits, or
  a leading country-code `"1"`); the value is reduced to 10 US digits
  before the lookup. Numbers that are not reducible to 10 digits are
  returned with status `"invalid_format"` and are **not** sent to the
  API.

- token:

  RPV API token. Defaults to the `REALPHONEVALIDATION_TOKEN` environment
  variable.

- base_url:

  RPV Turbo endpoint. Defaults to the documented Turbo path; override to
  match your RPV product tier if needed.

- pause:

  Seconds to wait between successive API calls, to respect RPV rate
  limits. Defaults to `0`.

## Value

A data frame with one row per element of `phone` and columns:

- `phone`:

  The original input string.

- `phone_clean`:

  The 10-digit number sent to the API, or `NA` when the input could not
  be reduced to 10 US digits.

- `rpv_status`:

  Raw status string returned by RPV (for example `"connected"`,
  `"disconnected-75"`, `"unreachable"`), `"invalid_format"` for numbers
  never sent, or `"api_error"` on an HTTP or parse failure.

- `rpv_connected`:

  Logical. `TRUE` when `rpv_status` begins with `"connected"`, `FALSE`
  when it begins with `"disconnected"`, and `NA` for every other
  (inconclusive, invalid, or error) outcome.

- `rpv_line_type`:

  `"mobile"` when RPV reports `iscell = "Y"`, `"landline"` when
  `iscell = "N"` (non-mobile; a VoIP line may report as either), or `NA`
  when unknown.

- `rpv_carrier`:

  Carrier name reported by RPV, or `NA`.

- `rpv_error`:

  Error text from RPV, or an HTTP status description, when the lookup
  failed; otherwise `NA`.

## Details

RPV Turbo returns a connected / disconnected status for mobile,
traditional landline, and VoIP numbers, plus the carrier name and a
mobile/landline indicator. It is the recommended service for
physician-office numbers because it documents US landline and VoIP
coverage, which some alternatives leave unconfirmed for live status.

## Endpoint and credentials

The RPV Turbo API is a single HTTP `GET` per number with query
parameters `token`, `phone` (10 US digits), and `output=json`. The exact
Turbo V3 endpoint path can change between RPV product tiers, so it is
exposed as `base_url`; confirm the current path against your RPV account
documentation and override `base_url` if it differs from the default.
Supply your token through the `token` argument or the
`REALPHONEVALIDATION_TOKEN` environment variable. Credentials are never
written to disk or logged by this function.

## Billing and inconclusive results

RPV may charge for inconclusive lookups (for example `"unreachable"`,
`"busy"`, or `"unknown"`). This function reports the raw status so those
outcomes are auditable; it does not suppress or retry them. Confirm the
billing policy for inconclusive lookups with RPV before a production
run.

## See also

[`mysterycall_validate_phone()`](https://mufflyt.github.io/mysterycall/reference/mysterycall_validate_phone.md)
for offline NANP syntactic validation;
[`mysterycall_no_longer_in_service()`](https://mufflyt.github.io/mysterycall/reference/mystercall_no_longer_in_service.md)
for Twilio dialing validation (which rings the line).

Other phone_validation:
[`mystercall_no_longer_in_service()`](https://mufflyt.github.io/mysterycall/reference/mystercall_no_longer_in_service.md)

## Examples

``` r
# Requires an active RealPhoneValidation token.
if (FALSE) { # \dontrun{
mysterycall_live_phone_status(
  c("(303) 555-1212", "212-555-1234", NA),
  token = Sys.getenv("REALPHONEVALIDATION_TOKEN")
)
} # }
```
