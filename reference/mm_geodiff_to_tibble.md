# Flatten pygeodiff list_changes JSON into a long tibble

Flatten pygeodiff list_changes JSON into a long tibble

## Usage

``` r
mm_geodiff_to_tibble(data, project, from_version, to_version, layer)
```

## Arguments

- data:

  List parsed from pygeodiff JSON (top-level `geodiff` key).

- project, from_version, to_version, layer:

  Character scalars for attaching to the tibble.

## Value

Long tibble.
