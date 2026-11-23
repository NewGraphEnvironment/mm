# Locate a Python interpreter that can import mergin and pygeodiff

Taken from the venv that also provides the mergin CLI - see
`.mm_python_bin()`. A bare PATH interpreter is never used: it would fail
much later, inside a subprocess, as a JSON parse error rather than a
missing dependency.

## Usage

``` r
mm_py_bin()
```

## Value

Character. Absolute path to the python binary.
