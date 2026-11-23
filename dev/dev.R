# Package setup, run interactively and once. Not idempotent.
# The scaffold was written by hand to soul's r-packages.md "Scaffold checklist":
# DESCRIPTION, MIT licence, testthat 3e, NEWS.md, pkgdown, the two flows workflows,
# and the hex sticker from data-raw/make_hexsticker.R.

# Hex sticker and favicons:
#   Rscript data-raw/make_hexsticker.R
#   Rscript -e 'pkgdown::build_favicons(overwrite = TRUE)'

# Python dependencies (mergin-client), from a source checkout:
#   uv lock --project inst/python
#   uv sync --project inst/python
