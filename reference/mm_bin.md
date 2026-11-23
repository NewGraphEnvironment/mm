# Locate the Mergin CLI

Resolved through `.mm_python_bin()`, so a
`uv tool install mergin-client` or a CLI on PATH works as well as the
package venv - which an installed package does not have, since
`inst/python/.venv` is `.Rbuildignore`d.

## Usage

``` r
mm_bin()
```

## Value

Character path to the mergin CLI binary.
