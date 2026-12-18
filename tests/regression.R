library(suppretrieval)
internal <- function(name) get(name, asNamespace("suppretrieval"))
stopifnot(identical(normalise_doi(c(" DOI:10.1234/ABC ", "https://doi.org/10.1234/X", "invalid")),
                    c("10.1234/abc", "10.1234/x", NA_character_)))
stopifnot(!internal("public_url")("https://127.0.0.1/secret"),
          !internal("public_url")("file:///tmp/test"),
          !internal("public_url")("https://user@example.org/x"),
          internal("public_url")("https://example.org/supplement.pdf"))
v <- supp_validation()
p <- subset(v, !is.na(expected_payloads) & expected_payloads > 0)
stopifnot(nrow(v) == 23L, nrow(p) == 15L, sum(!is.na(v$expected_payloads)) == 22L,
          sum(p$expected_payloads) == 30, sum(p$v3_matched_payloads) == 26,
          sum(p$v3_matched_payloads / p$expected_payloads >= .8) == 11,
          all(v$v3_extraneous_payloads == 0), !anyDuplicated(v$doi))
local({
  out <- tempfile("supp-test-")
  dir.create(out)
  on.exit(unlink(out, recursive = TRUE))
  cfg <- supp_config(providers = character(), email = "", elsevier_key = "", elsevier_insttoken = "")
  p <- supp_batch(c("10.1234/example", "10.1234/example", "invalid"), out, cfg)
  stopifnot(p$finished, p$completed == 1, p$duplicate_count == 1, p$invalid_count == 1,
            supp_progress(out)$completed == 1)
  d <- supp_report(out)
  stopifnot(nrow(d) == 1L, d$status == "none_found", d$total_unique_files == 0)
  stopifnot(supp_resume("10.1234/example", out, cfg)$completed == 1)
  folder <- file.path(out, "records", internal("sha")("10.1234/example"))
  stopifnot(length(list.files(folder, "^attempt-")) == 1L)
  # Synthetic files only: exercise file validation and SHA-256 deduplication.
  f <- tempfile(tmpdir = out, fileext = ".csv")
  writeLines(c("x,y", "1,2"), f)
  cnd <- internal("candidate")("https://example.org/supplement.csv", "manual",
                               "supplement.csv", "synthetic")
  a <- internal("save_payload")(f, "supplement.csv", "text/csv", cnd, folder, cfg)
  stopifnot(a$status == "downloaded")
  b <- internal("save_payload")(f, "duplicate.csv", "text/csv", cnd, folder, cfg)
  stopifnot(identical(a$sha256, b$sha256), identical(a$file, b$file))
  internal("atomic_json")(list(doi = "10.1234/example", finished = TRUE,
                               downloads = list(a, b)), file.path(folder, "manual-000001.json"))
  d <- supp_report(out)
  stopifnot(d$manual_files == 1, d$total_unique_files == 1)
  writeLines("changed", file.path(folder, a$file))
  stopifnot(supp_report(out)$total_unique_files == 0)
  bad <- tempfile(tmpdir = out)
  writeLines("<html><head><title>Article</title></head><body>Article</body></html>", bad)
  stopifnot(internal("save_payload")(bad, "article.html", "text/html", cnd, folder, cfg)$status == "rejected")
})
