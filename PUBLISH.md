# Publishing this package

The repository is already initialised with a first commit. Everything
below is run from the package root, in R unless marked `shell`.

## Step 0 — done

`DESCRIPTION`, `_pkgdown.yml`, `inst/CITATION` and `README.md` all point
at `Geoquinn/steer`. Nothing to change.

One thing left to confirm: the maintainer address in `DESCRIPTION` is
`george.quinn.home@gmail.com`. CRAN mails it for the life of the
package, so make sure it is one you will still read in three years. A
personal address usually outlives an institutional one.

## Step 1 — make it build

``` r

install.packages(c("devtools", "roxygen2", "testthat", "pkgdown"))

devtools::document()   # generates man/, rewrites NAMESPACE from the @export tags
devtools::test()       # ~40 tests, all offline
devtools::check()      # the real bar
```

`document()` will overwrite the hand-written `NAMESPACE`. That is
expected — roxygen owns that file, and the `@export` tags it reads are
already in place. It also creates the `man/*.Rd` help pages, which do
not exist yet.

**Expect failures on the first `test()` run.** The package was written
without a working R installation available, so it is statically checked
but unrun. The tests name the stage that breaks.

Then knit `scripts/steer_test_2020.Rmd` beside
`2020_Open_Ended_Class.xlsx`. It asserts that the package reproduces all
sixteen published Table 7 statistics through its own public API, and
prints a scorecard.

## Step 2 — GitHub

``` r

usethis::use_github()          # creates the remote, pushes, fills the URL fields
usethis::use_github_action("check-standard")   # optional; a workflow is already committed
```

If you would rather do it by hand:

``` shell
git remote add origin https://github.com/Geoquinn/steer.git
git push -u origin main
```

Two workflows are already in `.github/workflows/`: `R-CMD-check` runs on
Linux, macOS and Windows on every push, and `pkgdown` builds the
documentation site. For the site, enable GitHub Pages on the `gh-pages`
branch after the first successful run.

Anyone can then install it:

``` r

pak::pak("Geoquinn/steer")
```

## Step 3 — r-universe

Create a public repo named `geoquinn.r-universe.dev` containing one
file:

``` json
[ { "package": "steer", "url": "https://github.com/Geoquinn/steer" } ]
```

Within a few hours it builds binaries for every platform:

``` r

install.packages("steer", repos = "https://geoquinn.r-universe.dev")
```

No review, no waiting, no policy. This is the honest stopping point if
CRAN feels like more obligation than it is worth.

## Step 4 — a citable DOI

Connect Zenodo to your GitHub account, enable it for the `steer` repo,
then cut a release. Zenodo mints a DOI for that snapshot plus a concept
DOI that always resolves to the latest version. Cite the concept DOI.

``` r

usethis::use_version("minor")   # bumps DESCRIPTION and NEWS.md
# then tag a release on GitHub; Zenodo picks it up
```

Update `inst/CITATION` with the DOI and the POQ article details once
both exist. `inst/CITATION` currently marks the article as forthcoming —
that placeholder must be replaced before anyone cites it.

## Step 5 — CRAN, when you are ready

Not yet. Run 2024, 2016 and 2012 through the package first; each will
change the interface, and every change is cheap before CRAN and
expensive after. CRAN acceptance is a standing commitment: when a
dependency or R itself changes you get a two-week deadline, and missing
it archives the package.

When you do go:

``` r

devtools::check(remote = TRUE, manual = TRUE)
devtools::check_win_devel()
devtools::submit_cran()
```

`cran-comments.md` is written and makes the two points a reviewer of an
API client looks for first: no test or example touches a network service
or needs credentials, and nothing is written outside
[`tempdir()`](https://rdrr.io/r/base/tempfile.html).

Before submitting, run these:

``` r

urlchecker::url_check()             # dead URLs are an automatic rejection
spelling::spell_check_package()     # Language: en-GB is declared
devtools::check_man()               # every argument documented, every \value present
tools::showNonASCIIfile("R/train.R")  # currently clean; keep it that way
available::available("steer")       # confirm the name is still free
```

## What is already done

- Every example runs offline against
  [`steer_provider_mock()`](https://Geoquinn.github.io/steer/reference/steer_provider_mock.md)
  — none is wrapped in `\dontrun{}`, and none needs a key.
- The only example that writes a file writes to
  [`tempdir()`](https://rdrr.io/r/base/tempfile.html) and removes it.
- R sources are pure ASCII.
- `Language: en-GB` is declared, so British spellings do not trip the
  spell check.
- No unused entries in `Imports`.
- A vignette that builds without network access.
- `NEWS.md`, `cran-comments.md`, MIT `LICENSE` and `LICENSE.md`,
  `inst/CITATION`.
- CI for three operating systems and five R versions.

## Still yours to decide

- Whether the maintainer email should be personal or institutional.
- Whether to write a JOSS paper. `steer` is a plausible fit — tests,
  documentation, clear scope, a real research use case — and the
  reviewers look for the same things CRAN does, so Step 5’s cleanup
  covers it either way.
