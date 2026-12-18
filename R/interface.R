# User-facing helpers. The validated automatic retrieval engine remains unchanged.
supp_discover <- function(doi, config = supp_config()) {
  stopifnot(length(doi) == 1L)
  doi <- normalise_doi(doi)
  if (is.na(doi)) stop("Invalid DOI", call. = FALSE)
  discover_supp(doi, config, tempdir())
}

supp_progress <- function(output_dir = "supplementary-output") {
  path <- file.path(output_dir, "progress.json")
  if (!file.exists(path)) stop("No batch progress manifest found", call. = FALSE)
  jsonlite::fromJSON(path, simplifyVector = FALSE)
}

supp_resume <- function(dois, output_dir = "supplementary-output",
                        config = supp_config(), retry = FALSE, workers = 1L) {
  supp_batch(dois, output_dir, config, retry, workers)
}

supp_manual <- function(doi, urls, output_dir = "supplementary-output",
                        config = supp_config(), names = NULL) {
  stopifnot(length(doi) == 1L)
  doi <- normalise_doi(doi)
  if (is.na(doi)) stop("Invalid DOI", call. = FALSE)
  urls <- as.character(urls)
  if (!length(urls) || !all(vapply(urls, function(u)
    public_url(u) && grepl("^https://", u, ignore.case = TRUE), logical(1))))
    stop("Supply public HTTPS supplementary-file URLs", call. = FALSE)
  if (is.null(names)) names <- rep("", length(urls))
  stopifnot(length(names) == length(urls))
  folder <- file.path(output_dir, "records", sha(doi))
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  idx <- length(list.files(folder, pattern = "^manual-[0-9]+\\.json$")) + 1L
  path <- file.path(folder, sprintf("manual-%06d.json", idx))
  result <- list(schema = "suppretrieval-manual-v1", doi = doi, started_at = utc(),
                 finished = FALSE, downloads = list())
  atomic_json(result, path)
  for (i in seq_along(urls)) {
    cand <- candidate(urls[i], "manual", names[i], "user-supplied association")
    got <- tryCatch(fetch_candidate(cand, folder, config),
                    error = function(e) list(list(status = "failed",
                      reason = "download_processing_error", candidate = cand)))
    result$downloads <- c(result$downloads, got)
    atomic_json(result, path)
  }
  result$finished <- TRUE
  result$finished_at <- utc()
  atomic_json(result, path)
  result
}

supp_report <- function(output_dir = "supplementary-output", file = NULL) {
  template <- data.frame(doi = character(), status = character(),
    automated_files = integer(), manual_files = integer(), total_unique_files = integer(),
    filenames = character(), providers = character(), stringsAsFactors = FALSE)
  folders <- list.dirs(file.path(output_dir, "records"), recursive = FALSE,
                       full.names = TRUE)
  rows <- lapply(folders, function(folder) {
    read_record <- function(p) tryCatch(jsonlite::fromJSON(p, simplifyVector = FALSE),
                                        error = function(e) NULL)
    ap <- sort(list.files(folder, "^attempt-[0-9]+\\.json$", full.names = TRUE),
               decreasing = TRUE)
    latest <- if (length(ap)) read_record(ap[1L]) else NULL
    manual <- lapply(list.files(folder, "^manual-[0-9]+\\.json$", full.names = TRUE),
                     read_record)
    manual <- Filter(function(x) !is.null(x), manual)
    doi <- latest$doi %||% if (length(manual)) manual[[1L]]$doi else NULL
    if (is.null(doi)) return(NULL)
    valid <- function(xs) Filter(function(x) {
      if (!identical(x$status, "downloaded") || is.null(x$file)) return(FALSE)
      p <- file.path(folder, x$file)
      file.exists(p) && identical(file_sha(p), x$sha256)
    }, xs)
    auto <- valid(latest$downloads %||% list())
    man <- valid(unlist(lapply(manual, function(x) x$downloads), recursive = FALSE))
    hashes <- function(x) vapply(x, function(a) a$sha256, character(1))
    both <- c(auto, man)
    distinct <- both[!duplicated(hashes(both))]
    data.frame(doi = doi, status = latest$status %||% "manual_only",
      automated_files = length(unique(hashes(auto))),
      manual_files = length(unique(hashes(man))),
      total_unique_files = length(distinct),
      filenames = paste(vapply(distinct, function(a) a$original_name, character(1)),
                        collapse = "; "),
      providers = paste(unique(vapply(both, function(a) a$candidate$provider, character(1))),
                        collapse = "; "), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, c(list(template), rows))
  if (!is.null(file)) utils::write.csv(out, file, row.names = FALSE, na = "")
  out
}

supp_validation <- function() {
  utils::read.csv(system.file("extdata", "validation_oa.csv", package = "suppretrieval"),
                  stringsAsFactors = FALSE, na.strings = "")
}
