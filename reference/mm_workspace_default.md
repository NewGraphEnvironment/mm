# The workspace to use when the caller did not name one

The one whose role is `owner`. Guessing is not an option: a wrong
namespace is an `HTTP 404` with nothing to go on, so zero or several
owned workspaces errors while **naming the candidates** rather than
picking.

## Usage

``` r
mm_workspace_default()
```

## Value

Character scalar.
