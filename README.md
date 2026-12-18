# suppretrieval

[![R-CMD-check](https://github.com/nealhaddaway/suppretrieval/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/nealhaddaway/suppretrieval/actions/workflows/R-CMD-check.yaml)

DOI-driven supplementary file retrieval for evidence synthesis. Discover linked
files and repositories, download and validate payloads, and resume a batch
without needing to know the filenames in advance.

## Install from R or RStudio

```r
install.packages("remotes")  # once
remotes::install_github("nealhaddaway/suppretrieval")
library(suppretrieval)
```

Requires R >= 4.1.0. No terminal, paid service, account or LLM is needed for
public retrieval routes. The package is not currently on CRAN.

## Shiny app: upload RIS and download supplementary files

Install the optional app dependencies once, then launch from RStudio:

```r
install.packages(c("shiny", "callr", "zip", "filelock"))
library(suppretrieval)
supp_app()
```

Choose an RIS bibliography, review the number of records and unique DOIs, and
start retrieval. The worker runs in a separate local R process; progress shows
completed DOIs and files retrieved. Use **Stop and export partial results** to
end the current run and export verified files already obtained. On Windows,
the worker falls back to sequential retrieval. The app is local-only; it does
not deploy a public website or store data in a cloud service. Runs are saved in a private persistent local directory. Reopen a saved run or upload the identical RIS to continue from verified DOI checkpoints, export previous results, or start afresh in a new run. Continue uses the original timeout and worker settings; configuration changes or missing/invalid cached files trigger reprocessing. Delete a saved run from the app to remove its local files. The default recovery directory is `file.path(tools::R_user_dir("suppretrieval", "data"), "app-runs")`; override it with `supp_app(recovery_dir = "your-local-folder")`.
Large batches may take a long time and require sufficient local disk space.

The dashboard distinguishes input records, unique valid DOIs, missing DOI
records, records with possible supplements (verified downloads or potential
candidate files), records with verified retrieval, DOI-level deduplicated file
counts, records with incomplete checks, and records with no files identified.
Potential candidates are not proof that supplementary files exist; no files
identified is not proof of absence. Status explanations are shown below the
results table and included as a human-readable CSV label alongside the code.

The ZIP contains the inventory CSV and folders such as:

```text
supplementary_inventory.csv
supplementary_files/
  W000001/
    Data table.xlsx
    Supplementary figure.pdf
  W000002/
    Appendix.docx
```

The separately downloadable CSV is identical to the one inside the ZIP. It
contains one row per article-file combination, and one row with empty file
fields for each article with no verified files, including missing/invalid
DOIs. A generated workID identifies each input RIS record (stable for the
same input order). Duplicate DOIs are retrieved once but represented under
each input workID, with separate folder copies. Common article metadata
(title, authors, DOI, year, journal, abstract, keywords, etc.) and a JSON
column retaining all original RIS tags are included. Supplementary details
include supplementID, human-readable status and machine-readable status code, original_filename (best available published filename),
filename_in_zip, zip_path, provider, type, bytes, SHA-256, archive member
names/count, and retrieval status. Original filenames are preserved where
available; unsafe characters, reserved names, excessively long names and
within-work collisions are adjusted only for the ZIP path. Files for which
no original name is exposed use the best available fallback. CSV values
that could be interpreted as spreadsheet formulas are prefixed with an
apostrophe for safety. No download URLs or credentials are exported.

## Quick start

```r
# A verified open-access example from the benchmark
doi <- "10.1371/journal.pone.0309442"
out <- "supplementary-output"

supp_discover(doi)                 # inspect candidate links, without saving files
result <- supp_retrieve(doi, out)  # download and validate
result$status
supp_report(out, "inventory.csv")

# Batch retrieval from your own DOI CSV
refs <- read.csv("references.csv")
supp_batch(refs$DOI, out, workers = 2)
supp_progress(out)
supp_resume(refs$DOI, out, workers = 2)
# For a fresh discovery pass over unresolved records:
supp_resume(refs$DOI, out, retry = TRUE, workers = 2)
```

The DOI should identify an article, not the supplement itself. Automatic
retrieval does not require a supplementary filename. For a supplementary
download URL you have independently identified, use
`supp_manual(doi, urls, out)` with a vector of authorised public HTTPS URLs
(and optional `names`). Manual attempts are distinguished from automatic ones.

## What is supported?

Crossref explicit links; Europe PMC exact DOI, JATS and archive members;
Figshare resource DOI; DataCite exact relations; explicitly linked Zenodo and
Dryad records; authorised Elsevier object metadata; publisher HTML links;
optional local PDF links. Publisher heuristics include PLOS supplementary IDs,
Cambridge, Wiley, PeerJ, Springer, JOGH, OUP, Brill and Elsevier patterns.
Only DOI-based or explicit article linkage is used, not fuzzy title matching.

Optional environment variables: `SUPP_CONTACT_EMAIL`, `SCOPUS_API_TOKEN`,
`SCOPUS_INSTTOKEN`. Set these locally and never commit them. They are not required
for public routes. Elsevier credentials only go to its authorised API, with
redirects disabled for those requests. OpenAthens/browser login and access
control bypass are not supported; obtain authorised access manually, and use
the manual public-URL route if appropriate. For optional local PDFs use
`supp_config(pdf_dir = "private-pdfs")` and name each PDF by the SHA-256 hash of
the normalised DOI; Poppler's pdftotext is required for that route.

## Validation

The included [benchmark CSV](inst/extdata/validation_oa.csv) contains **23
verified open-access records** from a prior independent 30-record holdout,
including successful, failed and unassessable examples. It contains metadata
and counts only, not papers or supplementary file contents. See the
[methods and source-run links](inst/extdata/README.md).

| V3 historical replay, OA subset | Result |
|---|---:|
| Assessable papers | 22/23 |
| Papers with manually available supplements | 15 |
| Matched supplementary payloads | 26/30 (86.7%) |
| Positive papers with >=80% of files retrieved | 11/15 (73.3%) |
| Extraneous retrieved payloads | 0 |

```r
v <- supp_validation()
p <- subset(v, !is.na(expected_payloads) & expected_payloads > 0)
sum(p$v3_matched_payloads) / sum(p$expected_payloads)
mean(p$v3_matched_payloads / p$expected_payloads >= 0.8)

# Optional live worked example with five expected payloads:
supp_retrieve(v$doi[v$holdout_row == 4], output_dir = out)
```

V2 was independently assessed; V3 was tuned using earlier results, so this
is historical regression evidence, not an independent V3 performance estimate.
Matching is filename and association-based, not a byte-level comparison with
manual files. Network and publisher behaviour may change; no result is
guaranteed. No internet calls are made in package tests or installed examples.

## Progress and safeguards

`progress.json` tracks counts per batch. The private
`records/<DOI SHA256>/attempt-*.json` records route diagnostics, candidates,
validated payload hashes, results and status. `runs/<run-id>/` preserves input
and progress. Resume skips completed checkpoints with matching DOI, engine
configuration fingerprint and verified file hashes. Retry re-runs discovery.
Use only one independent writer per output directory. Parallel workers on
Windows fall back to sequential operation.

- `retrieved_all_identified`: all identified candidates retrieved; not a promise
  of completeness.
- `retrieved_with_unresolved_routes`: valid files plus unresolved routes.
- `identified_not_retrieved`: candidates found but none validated.
- `unable_to_assess` or `none_found`: no confirmed files; not proof of absence.
- `technical_failure`: an unexpected batch-level failure for that DOI.

File signatures and names are checked; SHA-256 deduplicates payloads. This is
not a malware scanner, and size limits are applied after download. Do not
execute downloaded macros or untrusted content. Keep outputs private; public
access is not automatically permission to redistribute. The package is not a
service for untrusted URLs or multi-tenant execution.

## Provenance and licence

V3 retrieval engine originally ported from
[ILRI-CGIAR/livestock_umbrella_review](https://github.com/ILRI-CGIAR/livestock_umbrella_review/commit/e9071811f6536b7dba0baf4313b88d79e19ab6f9).
Version 0.4.0 additionally preserves original filenames as export metadata; retrieval selection and validation rules are unchanged. See `MANIFEST.json` for version, validation and progress conventions.
GPL-3 applies to package code, not third-party publications or their
supplements.

Developed by Neal Haddaway. Issues and contributions welcome.
