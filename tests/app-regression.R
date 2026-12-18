library(suppretrieval)
i <- function(name) get(name, asNamespace("suppretrieval"))
local({
  root <- tempfile("app-test-")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE))
  ris <- file.path(root, "records.ris")
  writeLines(c("TY  - JOUR", "TI  - First article", "AU  - Smith, A",
    "AU  - Jones, B", "DO  - https://doi.org/10.1234/EXAMPLE",
    "AB  - A long abstract", "  continuation", "PY  - 2020", "ER  -",
    "TY  - JOUR", "T1  - Duplicate DOI", "UR  - https://doi.org/10.1234/example",
    "ER  -", "TY  - JOUR", "TI  - No DOI", "ER  -"), ris)
  a <- i("ris_parse")(ris)
  stopifnot(nrow(a) == 3L, identical(a$workID, c("W000001", "W000002", "W000003")),
    identical(a$DOI, c("10.1234/example", "10.1234/example", NA_character_)),
    a$authors[1] == "Smith, A; Jones, B", a$abstract[1] == "A long abstract continuation",
    a$title[2] == "Duplicate DOI")
  stopifnot(i("export_filename")("A file.csv", "A_file.csv") == "A file.csv",
    i("export_filename")("../A file.csv", "A_file.csv") == "A file.csv",
    i("export_filename")("A file.csv", "A_file.csv", "a file.csv") == "A file_2.csv",
    i("export_filename")("CON.csv", "CON.csv") == "_CON.csv")
  d <- file.path(root, "output")
  folder <- file.path(d, "records", i("sha")("10.1234/example"))
  dir.create(folder, recursive = TRUE)
  cfg <- supp_config(providers = character(), elsevier_key = "", elsevier_insttoken = "", email = "")
  cand <- i("candidate")("https://example.org/supplement.csv", "manual", "Data table.csv", "synthetic")
  f <- file.path(root, "synthetic.csv")
  writeLines(c("x,y", "1,2"), f)
  one <- i("save_payload")(f, "Data table.csv", "text/csv", cand, folder, cfg)
  writeLines(c("x,y", "3,4"), f)
  two <- i("save_payload")(f, "Data table.csv", "text/csv", cand, folder, cfg)
  stopifnot(one$source_filename == "Data table.csv", one$original_name == "Data_table.csv")
  i("atomic_json")(list(doi = a$DOI[1L], finished = TRUE, status = "retrieved_all_identified",
    candidates_identified = 2, downloads = list(one, two)), file.path(folder, "attempt-000001.json"))
  stage <- file.path(root, "stage")
  inv <- i("app_inventory")(a, d, stage)
  k <- i("app_kpis")(a, d, inv)
  stopifnot(k$records == 3L, k$indicated == 2L, k$retrieved == 2L, k$files == 2L, k$missing_doi == 1L, k$completed == 1L)
  stopifnot(inv$retrieval_status_label[1] == "All identified files retrieved [1]",
    i("app_status_label")("retrieved_with_unresolved_routes") == "Files retrieved; checks incomplete [2]")
  stopifnot(nrow(inv) == 5L, sum(!is.na(inv$supplementID)) == 4L,
    inv$retrieval_status[5] == "missing_or_invalid_doi",
    inv$filename_in_zip[1] == "Data table.csv", inv$filename_in_zip[2] == "Data table_2.csv",
    inv$zip_path[3] == "supplementary_files/W000002/Data table.csv")
  i("app_write_csv")(inv, file.path(stage, "supplementary_inventory.csv"))
  if (requireNamespace("zip", quietly = TRUE)) {
    z <- file.path(root, "export.zip")
    i("app_make_zip")(stage, z)
    zfiles <- zip::zip_list(z)$filename
    stopifnot(all(c("supplementary_inventory.csv", inv$zip_path[!is.na(inv$zip_path)]) %in% zfiles),
              length(zfiles) == 5L)
  }
  if (requireNamespace("shiny", quietly = TRUE) &&
      requireNamespace("zip", quietly = TRUE) && requireNamespace("filelock", quietly = TRUE)) {
    saved_root <- file.path(root, "saved-runs")
    old <- options(suppretrieval.recovery_dir = saved_root)
    on.exit(options(old), add = TRUE)
    rendered <- htmltools::renderTags(i("app_ui")())
    html <- as.character(rendered$html)
    head_html <- as.character(rendered$head)
    stopifnot(grepl("Upload RIS", html, fixed = TRUE),
              grepl('data-min="5"', html, fixed = TRUE),
              grepl('data-max="120"', html, fixed = TRUE),
              grepl("grid-template-columns:repeat(4,minmax(0,1fr))", head_html, fixed = TRUE))
    # KPI cards render only positive counts, with no placeholders.
    zero_k <- lapply(k, function(x) 0L)
    stopifnot(is.null(i("app_kpi_cards")(zero_k)))
    partial_k <- zero_k
    partial_k$records <- 3L
    partial_k$valid_dois <- 2L
    partial_html <- as.character(i("app_kpi_cards")(partial_k))
    all_html <- as.character(i("app_kpi_cards")(lapply(k, function(x) 1L)))
    count_cards <- function(x) length(regmatches(x, gregexpr('class="metric"', x, fixed = TRUE))[[1L]])
    stopifnot(count_cards(partial_html) == 2L, count_cards(all_html) == 8L,
              grepl("RIS records", partial_html, fixed = TRUE),
              !grepl("Records without DOI", partial_html, fixed = TRUE),
              grepl("Records without DOI", all_html, fixed = TRUE))
    nodoi <- file.path(root, "no-doi.ris")
    writeLines(c("TY  - JOUR", "TI  - No DOI", "ER  -"), nodoi)
    shiny::testServer(i("app_server"), {
      session$setInputs(ris = list(name = "no-doi.ris", size = file.info(nodoi)$size,
        type = "text/plain", datapath = nodoi))
      stopifnot(state$phase == "ready", nrow(state$articles) == 1L)
      session$setInputs(timeout = 4, workers = 1, start = 1)
      stopifnot(state$phase == "ready", is.null(state$run))
      session$setInputs(timeout = 5, workers = 1, start = 2)
      stopifnot(state$phase == "complete", nrow(state$inventory) == 1L,
        state$inventory$retrieval_status == "missing_or_invalid_doi",
        file.exists(file.path(state$run, "supplementary_files.zip")))
    })
    saved <- i("app_saved_runs")(saved_root)
    stopifnot(length(saved) == 1L, saved[[1L]]$phase == "complete",
      file.exists(file.path(saved[[1L]]$path, "articles.rds")))
    saved_path <- saved[[1L]]$path
    # A new Shiny session can resume the original run or start a separate one.
    shiny::testServer(i("app_server"), {
      session$setInputs(saved_run = basename(saved_path), open_saved = 1)
      stopifnot(state$phase == "recoverable", identical(state$run, saved_path))
      session$setInputs(resume = 1)
      stopifnot(state$phase == "complete", identical(state$run, saved_path))
      session$setInputs(timeout = 25, workers = 1, start = 1)
      stopifnot(state$phase == "complete", !identical(state$run, saved_path))
    })
    stopifnot(length(i("app_saved_runs")(saved_root)) == 2L)
    # Offline background worker exercises lock and persistent progress.
    run <- i("app_new_run")(saved_root, a, "example.ris", "test-hash", 25, 1L)
    worker <- i("app_start_worker")(character(), run, 25, 1L)
    worker$wait(timeout = 30000)
    stopifnot(!worker$is_alive(), isTRUE(worker$get_result()$finished),
      file.exists(file.path(run, "progress.json")), i("app_run_available")(run))
    # A completed checkpoint is not reprocessed during continuation.
    supp_retrieve("10.1234/example", run, cfg)
    checkpoint_dir <- file.path(run, "records", i("sha")("10.1234/example"))
    supp_batch(c("10.1234/example", "10.1234/second"), run, cfg)
    stopifnot(length(list.files(checkpoint_dir, "^attempt-")) == 1L,
      supp_progress(run)$completed == 2)
  }
})
