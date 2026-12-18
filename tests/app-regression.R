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
      requireNamespace("zip", quietly = TRUE)) {
    stopifnot(grepl("Upload RIS", as.character(i("app_ui")()), fixed = TRUE))
    nodoi <- file.path(root, "no-doi.ris")
    writeLines(c("TY  - JOUR", "TI  - No DOI", "ER  -"), nodoi)
    shiny::testServer(i("app_server"), {
      session$setInputs(ris = list(name = "no-doi.ris", size = file.info(nodoi)$size,
        type = "text/plain", datapath = nodoi))
      stopifnot(state$phase == "ready", nrow(state$articles) == 1L)
      session$setInputs(timeout = 25, workers = 1, start = 1)
      stopifnot(state$phase == "complete", nrow(state$inventory) == 1L,
        state$inventory$retrieval_status == "missing_or_invalid_doi",
        file.exists(file.path(state$run, "supplementary_files.zip")))
    })
  }
})
