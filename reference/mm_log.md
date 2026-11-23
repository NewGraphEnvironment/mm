# Client log helpers

Client log helpers

## Usage

``` r
mm_log_length(log_path)

mm_log_slice(log_path, n_pre)

mm_log_versions(lines, pattern)
```

## Arguments

- log_path:

  Character. `.mergin/client-log.txt`.

- n_pre:

  Integer. Line count before the call.

- lines:

  Character. Log lines.

- pattern:

  Character. Regex with one capture group.
