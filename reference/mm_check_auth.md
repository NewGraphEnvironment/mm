# Check Mergin Authentication

Verifies that Mergin credentials are available via environment
variables. The mergin CLI reads these natively. Errors with actionable
message if no auth is configured.

## Usage

``` r
mm_check_auth()
```

## Value

Invisible TRUE if auth is available. Errors otherwise.
