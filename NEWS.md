# suppretrieval 0.5.3

- Fix the KPI CSS regression test to inspect the rendered HTML head separately from the body.

# suppretrieval 0.5.2

- Hide zero-value KPI cards and use a compact four-column desktop grid, with up to two rows.

# suppretrieval 0.5.1

- Request timeout uses a bounded 5–120 second slider; invalid server inputs remain rejected.

# suppretrieval 0.5.0

- Persistent private local Shiny recovery runs, with resume, start afresh,
  export saved results, and explicit deletion.
- Human-readable status labels and explanatory notes, retaining status codes.
- KPIs distinguish articles with possible supplements, articles with verified
  files, DOI-level file counts, incomplete checks and records without DOIs.

# suppretrieval 0.4.0

- Local Shiny interface with RIS upload, background retrieval and live progress.
- ZIP of verified supplementary files organised by generated workID and a
  long-format CSV containing all RIS records, including unsuccessful works.
- Preserve source filename metadata alongside safe cache filenames.
- Offline regression checks for RIS parsing, duplicate DOIs, file naming,
  archive paths, inventory and Shiny server export.

# suppretrieval 0.3.0

- Standalone packaging of the livestock supplementary-retrieval V3 engine.
- Documented R interface for discovery, retrieval, batch progress, resumption,
  manual public URL ingestion, and checksum-verified reporting.
- Open-access-only historical benchmark, with manual adjudication and V2/V3
  comparison, reproducible summary calculations and offline regression tests.
