# Run a `mergin_history.py` subcommand and parse its JSON

The exit code alone is not trusted anywhere in this subsystem, so a run
that exits 0 with unparseable output is an error rather than an empty
result.

## Usage

``` r
mm_py_json(args, what)
```

## Arguments

- args:

  Character vector of arguments after the script path.

- what:

  Character. What was being fetched, for messages.

## Value

The parsed JSON, with `simplifyDataFrame = FALSE`.
