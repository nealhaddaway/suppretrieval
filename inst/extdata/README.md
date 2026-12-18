# Historical open-access holdout benchmark

This dataset is a metadata-only subset of the 30-record holdout randomly sampled
from the 548 eligible distinct DOIs not used in the development sample of the
ILRI-CGIAR livestock umbrella review (seed 20261217). The manual inventory was
checked against publisher evidence where there were discrepancies.

Only papers positively identified as open access are included; bronze-only cases
without independently verified open licensing and cases with uncertain access
are excluded. OA source and date are per row. Article open access does not imply
an open licence for every attached file: no article text, abstracts, supplement
contents, credentials, signed URLs or downloaded files are distributed here.
Titles, DOIs, filenames and counts are bibliographic or audit metadata.

- V2: independent manual holdout comparison, 17 December 2026.
- V3: replay on 18 December 2026, **not an independent validation** because the
  engine was revised in response to prior results.
- Source: https://github.com/ILRI-CGIAR/livestock_umbrella_review/commit/e9071811f6536b7dba0baf4313b88d79e19ab6f9
- V2 run: https://github.com/ILRI-CGIAR/livestock_umbrella_review/actions/runs/50096634018
- V3 run: https://github.com/ILRI-CGIAR/livestock_umbrella_review/actions/runs/50275063740
- Source engine identical to V3; no local-PDF route in these benchmark runs.
- Matching is filename/association-based, not an independent byte-for-byte
  comparison against manually downloaded files. ZIP containers count once.
- V3 retained the previously matched filenames and rejected two unrelated HTML
  pages. Remaining unresolved publisher routes are retained, not treated as
  confirmed absence.
- Blank expected count: manual assessment unavailable. Zero expected: no
  supplements identified manually, *not* proof of absence.
- One manually undercounted article was corrected from two to nine after its
  published article explicitly described the seven supporting figures.
- The benchmark is historical: changing publisher access and network conditions
  can change live results. OA filtering changes the sample and its estimand.
  Do not generalise this subset to all papers.

`validation_summary.json` provides counts derived from the CSV. To reproduce:

```r
v <- suppretrieval::supp_validation()
p <- subset(v, !is.na(expected_payloads) & expected_payloads > 0)
c(papers = nrow(v), assessable = sum(!is.na(v$expected_payloads)),
  positive = nrow(p), expected = sum(p$expected_payloads),
  matched = sum(p$v3_matched_payloads),
  at_least_80pct = sum(p$v3_matched_payloads / p$expected_payloads >= .8))
```

To repeat the live benchmark locally, explicitly opt in to network retrieval:
`supp_batch(v$doi, output_dir = "validation-private", config = supp_config(timeout=15, retries=1), workers=1)`.
Inspect unresolved outcomes and verify filenames against the inventory. Do not
commit the output directory. The replay is optional and is not executed by
package checks or examples.
