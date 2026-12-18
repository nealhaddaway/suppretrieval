# RIS-to-inventory helpers, independent of Shiny and network access.
ris_parse <- function(path) {
  lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
  lines <- iconv(lines, from = "UTF-8", to = "UTF-8", sub = "byte")
  if (length(lines)) lines[1L] <- sub("^\uFEFF", "", lines[1L])
  records <- list(); current <- list(); last <- NULL
  finish <- function() {
    if (length(current)) records[[length(records) + 1L]] <<- current
    current <<- list(); last <<- NULL
  }
  for (line in lines) {
    if (grepl("^[A-Z0-9]{2} +-[ ]?", line)) {
      tag <- substr(line, 1L, 2L)
      value <- trimws(sub("^[A-Z0-9]{2} +-[ ]?", "", line))
      if (tag == "ER") { finish(); next }
      if (tag == "TY" && length(current)) finish()
      current[[tag]] <- c(current[[tag]], value)
      last <- tag
    } else if (nzchar(trimws(line)) && !is.null(last)) {
      n <- length(current[[last]])
      current[[last]][n] <- paste(current[[last]][n], trimws(line))
    }
  }
  finish()
  if (!length(records)) stop("No RIS records found. Upload an RIS bibliography.")
  first <- function(x, tags) {
    for (tag in tags) {
      val <- x[[tag]]
      if (length(val) && any(nzchar(val))) return(val[which(nzchar(val))[1L]])
    }
    ""
  }
  join <- function(x, tags) {
    for (tag in tags) if (length(x[[tag]])) return(paste(x[[tag]], collapse = "; "))
    ""
  }
  rows <- lapply(seq_along(records), function(i) {
    x <- records[[i]]
    doi_candidates <- c(x$DO, x$DI)
    # Only DOI resolver URLs, not arbitrary links from the uploaded bibliography.
    doi_candidates <- c(doi_candidates, Filter(function(u)
      grepl("^https?://(dx\\.)?doi\\.org/", u, ignore.case = TRUE), x$UR %||% character()))
    norm <- normalise_doi(doi_candidates)
    valid <- which(!is.na(norm))
    raw_doi <- if (length(valid)) doi_candidates[valid[1L]] else if (length(doi_candidates)) doi_candidates[1L] else ""
    doi <- if (length(valid)) norm[valid[1L]] else NA_character_
    data.frame(workID = sprintf("W%06d", i), ris_record = i, DOI = doi,
      DOI_as_supplied = raw_doi, title = first(x, c("TI", "T1", "CT")),
      authors = join(x, c("AU", "A1")), year = first(x, c("PY", "Y1", "DA")),
      journal = first(x, c("JO", "JF", "T2", "JA", "J2")),
      publication_type = first(x, "TY"), volume = first(x, "VL"), issue = first(x, "IS"),
      start_page = first(x, "SP"), end_page = first(x, "EP"), publisher = first(x, "PB"),
      abstract = first(x, c("AB", "N2")), keywords = join(x, "KW"),
      language = first(x, "LA"), issn_isbn = join(x, "SN"), article_url = first(x, "UR"),
      ris_fields_json = as.character(jsonlite::toJSON(x, auto_unbox = FALSE)),
      stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

# Preserve spaces, punctuation and Unicode where compatible with extraction.
# Never trust an attachment to determine its output directory.
export_filename <- function(name, fallback, used = character()) {
  name <- basename(gsub("\\\\", "/", str1(name)))
  name <- gsub('[[:cntrl:]<>:"|?*]', "_", name)
  name <- sub("[. ]+$", "", name)
  if (!nzchar(name) || name %in% c(".", "..")) name <- str1(fallback)
  if (!nzchar(name)) name <- "supplement"
  if (grepl("^(CON|PRN|AUX|NUL|COM[0-9]|LPT[0-9])([.]|$)", name, ignore.case = TRUE))
    name <- paste0("_", name)
  ext <- tools::file_ext(name)
  fallback_ext <- tools::file_ext(fallback)
  if (!nzchar(ext) && nzchar(fallback_ext)) { ext <- fallback_ext; name <- paste0(name, ".", ext) }
  stem <- if (nzchar(ext)) tools::file_path_sans_ext(name) else name
  # Truncate the stem, not the extension, using bytes for filesystem compatibility.
  stem <- substr(stem, 1L, 150L)
  while (nchar(stem, type = "bytes") > 170L) stem <- substr(stem, 1L, nchar(stem) - 1L)
  suffix <- if (nzchar(ext)) paste0(".", substr(ext, 1L, 20L)) else ""
  name <- paste0(stem, suffix)
  i <- 1L
  while (tolower(name) %in% tolower(used)) {
    i <- i + 1L; name <- paste0(stem, "_", i, suffix)
  }
  name
}

# Completed batch results include failures that have no DOI checkpoint.
app_results <- function(output_dir) {
  runs <- sort(list.dirs(file.path(output_dir, "runs"), recursive = FALSE, full.names = TRUE), decreasing = TRUE)
  if (!length(runs)) return(list())
  progress <- tryCatch(jsonlite::fromJSON(file.path(output_dir, "progress.json"), simplifyVector = FALSE), error = function(e) NULL)
  selected <- if (!is.null(progress$run_id)) runs[basename(runs) == progress$run_id] else character()
  path <- file.path(if (length(selected)) selected[1L] else runs[1L], "results.json")
  if (!file.exists(path)) return(list())
  x <- tryCatch(jsonlite::fromJSON(path, simplifyVector = FALSE),
    error = function(e) list())
  x
}

app_inventory <- function(articles, output_dir, stage, incomplete_status = "not_processed") {
  dir.create(stage, recursive = TRUE, showWarnings = FALSE)
  batch <- app_results(output_dir)
  batch_dois <- vapply(batch, function(a) str1(a$doi), character(1))
  rows <- vector("list", nrow(articles))
  # Cache manifests per distinct DOI, and verify each downloaded hash before export.
  cache <- new.env(hash = TRUE, parent = emptyenv())
  for (i in seq_len(nrow(articles))) {
    article <- articles[i, , drop = FALSE]
    doi <- article$DOI
    result <- NULL; files <- list(); status <- "missing_or_invalid_doi"
    if (!is.na(doi)) {
      folder <- file.path(output_dir, "records", sha(doi))
      if (exists(doi, cache, inherits = FALSE)) {
        entry <- get(doi, cache, inherits = FALSE)
      } else {
        p <- sort(list.files(folder, "^attempt-[0-9]+[.]json$", full.names = TRUE),
                  decreasing = TRUE)
        result <- if (length(p)) tryCatch(jsonlite::fromJSON(p[1L], simplifyVector = FALSE),
                                           error = function(e) NULL) else NULL
        idx <- match(doi, batch_dois)
        batch_status <- if (!is.na(idx)) batch[[idx]]$status else NULL
        status <- if (identical(batch_status, "technical_failure")) batch_status else
          if (isTRUE(result$finished)) result$status else incomplete_status
        candidates <- Filter(function(x) identical(x$status, "downloaded"), result$downloads %||% list())
        valid <- Filter(function(x) {
          f <- file.path(folder, x$file)
          file.exists(f) && identical(file_sha(f), x$sha256)
        }, candidates)
        if (length(valid) < length(candidates)) status <- "cached_file_invalid"
        if (length(valid)) valid <- valid[!duplicated(vapply(valid, function(x) x$sha256, character(1)))]
        entry <- list(status = status, files = valid, result = result)
        assign(doi, entry, envir = cache)
      }
      status <- entry$status; files <- entry$files; result <- entry$result
    }
    base <- data.frame(retrieval_status = status, retrieval_status_label = app_status_label(status),
      supplementary_file_count = length(files),
      candidates_identified = if (is.null(result)) NA_integer_ else result$candidates_identified %||% length(result$candidates %||% list()),
      stringsAsFactors = FALSE)
    if (!length(files)) {
      rows[[i]] <- cbind(article, base, data.frame(supplementID = NA_character_,
        original_filename = NA_character_, filename_in_zip = NA_character_, zip_path = NA_character_,
        provider = NA_character_, file_type = NA_character_, bytes = NA_real_, sha256 = NA_character_,
        archive_member_count = NA_integer_, archive_members = NA_character_, stringsAsFactors = FALSE))
      next
    }
    used <- character()
    dest <- file.path(stage, "supplementary_files", article$workID)
    dir.create(dest, recursive = TRUE, showWarnings = FALSE)
    payload_rows <- lapply(seq_along(files), function(j) {
      x <- files[[j]]
      source_name <- x$source_filename %||% x$original_name
      filename <- export_filename(source_name, x$original_name, used)
      used <<- c(used, filename)
      if (!file.copy(file.path(folder, x$file), file.path(dest, filename), overwrite = FALSE))
        stop("Could not copy verified file into the ZIP staging directory.")
      data.frame(supplementID = sprintf("%s-S%03d", article$workID, j),
        original_filename = source_name, filename_in_zip = filename,
        zip_path = paste("supplementary_files", article$workID, filename, sep = "/"),
        provider = x$candidate$provider, file_type = x$kind, bytes = x$bytes,
        sha256 = x$sha256, archive_member_count = x$archive_member_count %||% 0L,
        archive_members = paste(unlist(x$archive_members), collapse = "; "), stringsAsFactors = FALSE)
    })
    rows[[i]] <- cbind(article[rep(1L, length(files)), , drop = FALSE],
      base[rep(1L, length(files)), , drop = FALSE], do.call(rbind, payload_rows))
  }
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

app_write_csv <- function(x, path) {
  # Neutralize CSV formula injection in spreadsheet programs.
  x[] <- lapply(x, function(v) {
    if (!is.character(v)) return(v)
    hit <- !is.na(v) & grepl("^[[:space:]]*[=+@-]", v)
    v[hit] <- paste0("'", v[hit])
    v
  })
  utils::write.csv(x, path, row.names = FALSE, na = "", fileEncoding = "UTF-8")
}

app_make_zip <- function(stage, path) {
  files <- c("supplementary_inventory.csv",
    if (dir.exists(file.path(stage, "supplementary_files"))) "supplementary_files")
  zip::zipr(path, files = files, root = stage, include_directories = FALSE, recurse = TRUE, mode = "mirror")
}
