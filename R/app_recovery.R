# Local recovery storage. No credentials are persisted in the app metadata.
app_recovery_dir <- function() file.path(tools::R_user_dir("suppretrieval", "data"), "app-runs")

app_status_label <- function(x) {
  labels <- c(retrieved_all_identified = "All identified files retrieved [1]",
    retrieved_with_unresolved_routes = "Files retrieved; checks incomplete [2]",
    identified_not_retrieved = "Possible files found; none retrieved [3]",
    unable_to_assess = "Could not assess [4]", none_found = "No files identified [4]",
    missing_or_invalid_doi = "Missing or invalid DOI", interrupted = "Interrupted; results may be partial [5]",
    not_processed = "Not yet processed", running = "In progress", technical_failure = "Technical failure [4]", cached_file_invalid = "Saved file missing or invalid [6]")
  out <- unname(labels[x])
  out[is.na(out)] <- "Unknown status"
  out
}

app_saved_runs <- function(root) {
  dirs <- list.dirs(root, recursive = FALSE, full.names = TRUE)
  rows <- lapply(dirs, function(d) {
    m <- tryCatch(jsonlite::fromJSON(file.path(d, "app-run.json"), simplifyVector = FALSE),
                  error = function(e) NULL)
    if (is.null(m) || !identical(m$schema, "suppretrieval-app-v1") ||
        !file.exists(file.path(d, "articles.rds"))) return(NULL)
    m$path <- d
    m
  })
  rows <- Filter(Negate(is.null), rows)
  rows[order(vapply(rows, function(m) str1(m$created_at), character(1)), decreasing = TRUE)]
}

app_new_run <- function(root, articles, source_name, source_hash, timeout, workers) {
  dir.create(root, recursive = TRUE, showWarnings = FALSE, mode = "0700")
  run <- tempfile("run-", tmpdir = root)
  if (!dir.create(run, mode = "0700")) stop("Could not create recovery directory")
  saveRDS(articles, file.path(run, "articles.rds"))
  meta <- list(schema = "suppretrieval-app-v1", source_name = basename(source_name),
    source_hash = source_hash, created_at = utc(), updated_at = utc(), phase = "ready",
    records = nrow(articles), timeout = timeout, workers = workers)
  atomic_json(meta, file.path(run, "app-run.json"))
  run
}

app_run_meta <- function(run) {
  jsonlite::fromJSON(file.path(run, "app-run.json"), simplifyVector = FALSE)
}

app_set_phase <- function(run, phase) {
  m <- app_run_meta(run); m$phase <- phase; m$updated_at <- utc()
  atomic_json(m, file.path(run, "app-run.json"))
}

app_latest_checkpoint <- function(run, doi) {
  folder <- file.path(run, "records", sha(doi))
  paths <- sort(list.files(folder, "^attempt-[0-9]+[.]json$", full.names = TRUE),
                decreasing = TRUE)
  if (!length(paths)) return(NULL)
  tryCatch(jsonlite::fromJSON(paths[1L], simplifyVector = FALSE), error = function(e) NULL)
}

# Counts are per input record (including repeated DOIs), except the payload
# count, which deduplicates by DOI and checksum. During retrieval use atomic
# checkpoints; export independently verifies file checksums.
app_kpis <- function(articles, run = NULL, inventory = NULL) {
  dois <- unique(articles$DOI[!is.na(articles$DOI)])
  status <- rep("not_processed", length(dois)); counts <- integer(length(dois))
  possible <- logical(length(dois)); completed <- logical(length(dois))
  if (!is.null(run)) {
    batch <- app_results(run)
    bd <- vapply(batch, function(x) str1(x$doi), character(1))
    for (i in seq_along(dois)) {
      d <- dois[i]; x <- app_latest_checkpoint(run, d)
      if (!is.null(x)) {
        good <- Filter(function(a) identical(a$status, "downloaded") &&
          file.exists(file.path(run, "records", sha(d), a$file)), x$downloads %||% list())
        counts[i] <- length(unique(vapply(good, function(a) a$sha256, character(1))))
        possible[i] <- counts[i] > 0 || length(x$candidates %||% list()) > 0 ||
          (x$candidates_identified %||% 0) > 0
        completed[i] <- isTRUE(x$finished)
        status[i] <- if (completed[i]) x$status else "running"
      }
      j <- match(d, bd)
      if (!is.na(j) && identical(batch[[j]]$status, "technical_failure")) {
        completed[i] <- TRUE; status[i] <- "technical_failure"
      }
    }
  }
  if (!is.null(inventory)) {
    for (i in seq_along(dois)) {
      x <- inventory[!is.na(inventory$DOI) & inventory$DOI == dois[i], , drop = FALSE]
      if (!nrow(x)) next
      counts[i] <- length(unique(x$sha256[!is.na(x$sha256)]))
      status[i] <- x$retrieval_status[1L]
      possible[i] <- counts[i] > 0 || any(x$candidates_identified > 0, na.rm = TRUE)
      completed[i] <- !status[i] %in% c("interrupted", "not_processed", "running")
    }
  }
  idx <- match(articles$DOI, dois)
  ambiguous <- status %in% c("retrieved_with_unresolved_routes", "identified_not_retrieved",
    "unable_to_assess", "technical_failure", "interrupted", "cached_file_invalid")
  list(records = nrow(articles), valid_dois = length(dois), missing_doi = sum(is.na(idx)),
    completed = sum(completed), indicated = sum(possible[idx], na.rm = TRUE),
    retrieved = sum(counts[idx] > 0, na.rm = TRUE), files = sum(counts),
    unresolved = sum(ambiguous[idx], na.rm = TRUE),
    no_files_identified = sum(status[idx] == "none_found", na.rm = TRUE))
}

# The worker owns a lock for the whole run, protecting a recovery directory
# even if the parent R session is terminated unexpectedly.
app_start_worker <- function(dois, run, timeout, workers) {
  worker <- function(dois, run, timeout, workers) {
    lock <- filelock::lock(file.path(run, ".worker.lock"), timeout = 0)
    if (is.null(lock)) stop("Saved run is still active")
    on.exit(filelock::unlock(lock))
    suppretrieval::supp_batch(dois, output_dir = run,
      config = suppretrieval::supp_config(timeout = timeout), workers = workers)
  }
  environment(worker) <- baseenv()
  callr::r_bg(worker, args = list(dois = dois, run = run, timeout = timeout,
    workers = as.integer(workers)), libpath = .libPaths(), supervise = TRUE,
    stdout = file.path(run, "worker.log"), stderr = file.path(run, "worker-error.log"))
}

app_run_available <- function(run) {
  lock <- filelock::lock(file.path(run, ".worker.lock"), timeout = 0)
  if (is.null(lock)) return(FALSE)
  filelock::unlock(lock)
  TRUE
}
