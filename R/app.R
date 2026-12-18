# Local, single-user Shiny interface. No browser-side external services.
app_ui <- function() {
  t <- shiny::tags
  shiny::fluidPage(
    t$head(t$meta(name = "viewport", content = "width=device-width, initial-scale=1"),
      t$style(shiny::HTML("
      :root{--ink:#19332d;--green:#176d5b;--muted:#61786f;--line:#dce7e1;--bg:#f3f7f4}
      body{background:var(--bg);font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',sans-serif;color:var(--ink);font-size:14px}
      .container-fluid{max-width:1200px;padding:32px 28px 48px}
      .hero{background:#173f36;border-radius:18px;padding:32px 36px;color:#fff;display:flex;justify-content:space-between;align-items:center;gap:20px;margin-bottom:24px}
      .hero h1{font-size:34px;font-weight:750;letter-spacing:-1.5px;margin:0 0 7px}
      .hero p{color:#c4dfd1;max-width:580px;margin:0;line-height:1.6;font-size:15px}
      .local{background:#295448;border:1px solid #53806d;padding:8px 13px;border-radius:20px;white-space:nowrap;font-size:12px;color:#e0f3e8}
      .layout{display:grid;grid-template-columns:minmax(260px,340px) minmax(0,1fr);gap:20px;align-items:start}
      .panelx{background:white;border:1px solid var(--line);border-radius:15px;padding:24px;margin-bottom:20px;box-shadow:0 3px 12px #19332d08}
      .panelx h2{margin:0 0 6px;font-size:20px;font-weight:700;letter-spacing:-.4px}.panelx p{line-height:1.55;color:var(--muted);margin-bottom:18px}
      .step{font-size:12px;text-transform:uppercase;letter-spacing:1.5px;color:var(--green);font-weight:700;margin-bottom:9px}
      .btn{border-radius:8px;font-weight:650;padding:10px 14px;white-space:normal}
      .btn-primary,.btn-primary:focus{background:var(--green);border:1px solid var(--green);color:white}.btn-primary:hover{background:#125748;border-color:#125748}
      .btn-default{color:var(--green);border:1px solid #a9c5b6;background:#fff}.btn-default:hover{background:#e8f2ed;color:#134b3c;border-color:#a9c5b6}
      .btn-block{width:100%}.control-label{color:var(--ink);font-weight:650}.form-control{border-radius:8px;border-color:#ccd9d2;box-shadow:none}
      .input-group .btn{padding:7px 12px;border-radius:8px 0 0 8px}.input-group .form-control{height:36px}
      .file-preview{background:#eef5f0;padding:12px 14px;border-radius:9px;margin-top:12px;color:#315b4e;overflow-wrap:anywhere}
      .state{padding:12px 14px;border-radius:9px;background:#eef5f0;color:#295448;margin:12px 0;line-height:1.5}
      .state.warn{background:#fff5de;color:#715317}.state.error{background:#fbe9e6;color:#852c2c}
      .metrics{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:8px;margin:10px 0}
      .metric{min-width:0;padding:10px;background:#f7faf8;border:1px solid var(--line);border-radius:9px}
      .saved-actions{display:flex;gap:8px;flex-wrap:wrap;margin-top:10px}.stack-actions{display:grid;gap:8px}.metric small{color:var(--muted);display:block;font-size:11.5px;line-height:1.25;overflow-wrap:anywhere}.metric strong{display:block;font-size:22px;line-height:1.1;font-weight:700;margin-bottom:3px;font-variant-numeric:tabular-nums}
      .progress-track{height:10px;background:#e4eee8;border-radius:10px;overflow:hidden;margin:14px 0 6px}
      .progress-fill{background:#26896a;height:100%;transition:width .25s}.progress-label{font-size:12px;color:var(--muted);font-variant-numeric:tabular-nums}
      .downloads{display:flex;gap:10px;flex-wrap:wrap;margin:16px 0}
      .table-wrap{overflow-x:auto;max-height:385px;overflow-y:auto}
      .table{font-size:13px;margin:0}.table>thead>tr>th{background:#edf4ef;color:#3c6253;position:sticky;top:0;border-bottom:1px solid var(--line);white-space:nowrap}
      .table>tbody>tr>td{border-top:1px solid #e8eee9;vertical-align:top}
      .foot{color:var(--muted);margin:12px 0 0;font-size:12px;line-height:1.6}
      .divider{height:1px;background:var(--line);margin:20px 0}
      @media(max-width:780px){.layout{grid-template-columns:1fr}.hero{padding:24px;align-items:flex-start;flex-direction:column}.container-fluid{padding:16px}.panelx{padding:18px}}
      @media(max-width:480px){.metrics{grid-template-columns:repeat(2,minmax(0,1fr))}.metric strong{font-size:20px}}
      "))),
    t$div(class = "hero", t$div(t$h1("suppretrieval"),
      t$p("Retrieve supplementary files from your bibliography, then export the files and a linked, analysis-ready inventory.")),
      t$span(class = "local", shiny::icon("lock"), " Local session")),
    t$div(class = "layout",
      t$div(
        t$section(class = "panelx", t$h2("Upload RIS"), t$p("Choose an RIS export from your reference manager or review software."),
          shiny::fileInput("ris", NULL, accept = c(".ris", ".txt", "application/x-research-info-systems"),
                           buttonLabel = "Choose file", placeholder = "No file selected"),
          shiny::uiOutput("file_summary"), t$div(class = "divider"),
          shiny::uiOutput("recovery_controls"), t$div(class = "divider"),
          shiny::sliderInput("timeout", "Request timeout (seconds)", value = 25, min = 5, max = 120, step = 1, ticks = FALSE),
          shiny::numericInput("workers", "Parallel DOI workers", value = 1, min = 1, max = 4, step = 1),
          shiny::uiOutput("controls"),
          t$p(class = "foot", "Downloads are attempted using public or configured authorised access. No filenames are required.")),
        t$section(class = "panelx", t$h2("Your files stay local"),
          t$p("Runs and downloaded files are saved in a local recovery folder until you delete them. Reopen a saved run after closing the app or restarting R."),
          t$p(class = "foot", "Only DOIs are submitted for discovery. The RIS metadata and downloaded files are not uploaded to a third-party service. Do not redistribute attachments without permission."))),
      t$div(
        t$section(class = "panelx", t$h2("Progress"), shiny::uiOutput("run_state"), shiny::uiOutput("metrics"),
          shiny::uiOutput("progress_bar"),
          t$p(class = "foot", "A missing file or unresolved route does not establish that supplements are absent.")),
        t$section(class = "panelx", t$h2("Download files and inventory"),
          shiny::uiOutput("export_controls"),
          t$div(class = "table-wrap", shiny::tableOutput("preview")),
          t$p(class = "foot", shiny::textOutput("preview_note", inline = TRUE)),
          shiny::uiOutput("status_notes")))),
    t$div(class = "foot", "suppretrieval ", as.character(utils::packageVersion("suppretrieval")),
      " | ", t$a("Source code and documentation", href = "https://github.com/nealhaddaway/suppretrieval", target = "_blank", rel = "noopener"))
  )
}

app_kpi_cards <- function(k) {
  t <- shiny::tags
  labels <- c(records = "RIS records", valid_dois = "Unique valid DOIs",
    missing_doi = "Records without DOI", indicated = "Records with possible supplements",
    retrieved = "Records with files retrieved", files = "Files retrieved (per DOI)",
    unresolved = "Records with incomplete checks",
    no_files_identified = "Records with no files identified")
  values <- vapply(names(labels), function(key) {
    value <- k[[key]]
    if (length(value) == 1L) as.numeric(value) else 0
  }, numeric(1))
  active <- which(is.finite(values) & values > 0)
  if (!length(active)) return(NULL)
  cards <- lapply(active, function(j) {
    t$div(class = "metric", t$strong(unname(values[j])), t$small(unname(labels[j])))
  })
  t$div(t$div(class = "metrics", cards),
    t$p(class = "foot", "Possible supplements includes retrieved files and unverified candidates. Record counts include duplicate DOIs; file counts deduplicate by DOI and checksum. No files identified does not prove absence."))
}

app_server <- function(input, output, session, recovery_dir = getOption("suppretrieval.recovery_dir", app_recovery_dir())) {
  t <- shiny::tags
  dir.create(recovery_dir, recursive = TRUE, showWarnings = FALSE, mode = "0700")
  state <- shiny::reactiveValues(articles = NULL, message = "Upload an RIS file to begin.",
    phase = "empty", process = NULL, run = NULL, progress = NULL, inventory = NULL,
    stage = NULL, source_name = NULL, source_hash = NULL, saved_revision = 0L, tick = 0L)
  stop_process <- function() {
    p <- shiny::isolate(state$process)
    if (!is.null(p) && p$is_alive()) {
      try(p$kill_tree(), silent = TRUE)
      if (p$is_alive()) try(p$kill(), silent = TRUE)
      try(p$wait(timeout = 3000), silent = TRUE)
    }
  }
  session$onSessionEnded(function() {
    stop_process()
    # Recovery files are intentionally retained after closing the session.
  })

  refresh_saved <- function() state$saved_revision <- state$saved_revision + 1L
  load_saved <- function(run) {
    if (!app_run_available(run)) stop("This run is still active. Wait for the worker to finish.")
    m <- app_run_meta(run)
    state$articles <- readRDS(file.path(run, "articles.rds"))
    state$run <- run; state$source_name <- m$source_name; state$source_hash <- m$source_hash
    state$inventory <- NULL; state$stage <- NULL; state$progress <- NULL; state$process <- NULL
    state$phase <- "recoverable"
    shiny::updateSliderInput(session, "timeout", value = m$timeout)
    shiny::updateNumericInput(session, "workers", value = m$workers)
    state$message <- "Saved run opened. Continue using verified checkpoints, export saved results, or start afresh."
    state$tick <- state$tick + 1L
  }
  output$recovery_controls <- shiny::renderUI({
    state$saved_revision
    runs <- app_saved_runs(recovery_dir)
    if (identical(state$phase, "running")) return(t$p(class = "foot", "Recovery is saved automatically."))
    if (!length(runs)) return(t$p(class = "foot", "No saved runs yet. Retrieval is saved automatically."))
    ids <- vapply(runs, function(m) basename(m$path), character(1))
    labels <- vapply(runs, function(m) paste(m$source_name, "|", m$records, "records |", m$created_at, "|", m$phase), character(1))
    selected <- if (!is.null(state$run)) basename(state$run) else ids[1L]
    t$div(t$h2("Recover a saved run"),
      shiny::selectInput("saved_run", "Local runs", choices = stats::setNames(ids, labels), selected = selected),
      shiny::actionButton("open_saved", "Open saved run", class = "btn-default btn-block"),
      t$p(class = "foot", "Starting afresh creates a new run; previous work is not overwritten."))
  })
  shiny::observeEvent(input$open_saved, {
    if (identical(state$phase, "running")) return()
    runs <- app_saved_runs(recovery_dir)
    hit <- Filter(function(m) identical(basename(m$path), input$saved_run), runs)
    if (!length(hit)) return()
    tryCatch(load_saved(hit[[1L]]$path), error = function(e)
      shiny::showNotification(conditionMessage(e), type = "error"))
  })
  shiny::observeEvent(input$ris, {
    if (identical(state$phase, "running")) {
      shiny::showNotification("Stop the current run before uploading another bibliography.", type = "warning")
      return()
    }
    state$articles <- NULL; state$inventory <- NULL; state$progress <- NULL
    state$stage <- NULL; state$run <- NULL; state$process <- NULL
    tryCatch({
      if (input$ris$size > 50 * 1024^2) stop("RIS file exceeds 50 MB.")
      x <- ris_parse(input$ris$datapath)
      state$articles <- x
      state$source_name <- basename(input$ris$name)
      state$source_hash <- file_sha(input$ris$datapath)
      state$phase <- "ready"
      state$message <- "Bibliography loaded. Start retrieval when ready."
      matching <- Filter(function(m) identical(m$source_hash, state$source_hash), app_saved_runs(recovery_dir))
      if (length(matching)) load_saved(matching[[1L]]$path)
    }, error = function(e) {
      state$phase <- "error"; state$message <- conditionMessage(e)
    })
  })

  output$file_summary <- shiny::renderUI({
    x <- state$articles
    if (is.null(x)) return(NULL)
    t$div(class = "file-preview", t$strong(nrow(x), " records"), t$br(),
      length(unique(x$DOI[!is.na(x$DOI)])), " unique valid DOIs", t$br(),
      sum(is.na(x$DOI)), " records without a valid DOI")
  })

  output$controls <- shiny::renderUI({
    if (identical(state$phase, "running")) {
      shiny::actionButton("stop", "Stop and export partial results", class = "btn-default btn-block",
                          icon = shiny::icon("stop"))
    } else if (!is.null(state$articles)) {
      t$div(class = "stack-actions",
        if (!is.null(state$run)) shiny::actionButton("resume", "Continue saved run",
          class = "btn-primary btn-block", icon = shiny::icon("play")),
        shiny::actionButton("start", if (is.null(state$run)) "Start retrieval" else "Start afresh",
          class = if (is.null(state$run)) "btn-primary btn-block" else "btn-default btn-block"),
        if (!is.null(state$run)) shiny::actionButton("export_saved", "Export saved results", class = "btn-default btn-block"),
        if (!is.null(state$run)) shiny::actionButton("delete_run", "Delete this saved run", class = "btn-default btn-block"))
    }
  })

  prepare <- function(incomplete_status) {
    state$phase <- "preparing"; state$message <- "Preparing verified files and the inventory."
    app_set_phase(state$run, if (incomplete_status == "interrupted") "stopped" else "complete")
    refresh_saved()
    tryCatch({
      stage <- file.path(state$run, "export")
      unlink(stage, recursive = TRUE, force = TRUE)
      inventory <- app_inventory(state$articles, state$run, stage, incomplete_status)
      app_write_csv(inventory, file.path(stage, "supplementary_inventory.csv"))
      app_make_zip(stage, file.path(state$run, "supplementary_files.zip"))
      state$inventory <- inventory; state$stage <- stage
      state$phase <- if (incomplete_status == "interrupted") "stopped" else "complete"
      state$message <- if (state$phase == "stopped") "Stopped. Verified files and partial results are ready."
        else "Retrieval finished. Your files and long-format inventory are ready."
    }, error = function(e) {
      state$phase <- "error"; state$message <- paste("Export could not be prepared:", conditionMessage(e))
    })
  }

  start_run <- function(resume = FALSE) {
    shiny::req(state$articles)
    if (identical(state$phase, "running")) return()
    timeout <- input$timeout; workers <- input$workers
    if (resume) {
      shiny::req(state$run)
      if (!app_run_available(state$run)) {
        shiny::showNotification("This run is still active; wait before continuing.", type = "warning"); return()
      }
      meta <- app_run_meta(state$run); timeout <- meta$timeout; workers <- meta$workers
    }
    if (length(timeout) != 1L || !is.numeric(timeout) || !is.finite(timeout) || timeout < 5 || timeout > 120 ||
        length(workers) != 1L || is.na(workers) || workers < 1 || workers > 4) {
      shiny::showNotification("Request timeout must be 5 to 120 seconds; workers must be 1 to 4.", type = "error"); return()
    }
    state$inventory <- NULL; state$stage <- NULL; state$progress <- NULL; state$process <- NULL
    if (!resume) {
      state$run <- app_new_run(recovery_dir, state$articles, state$source_name,
        state$source_hash, timeout, workers)
      refresh_saved()
    }
    run <- state$run
    dois <- unique(state$articles$DOI[!is.na(state$articles$DOI)])
    if (!length(dois)) { prepare("not_processed"); return() }
    app_set_phase(run, "running")
    state$phase <- "running"
    state$message <- if (resume) "Continuing from valid saved checkpoints using the original run settings."
      else "Retrieving supplementary files. You can stop and export at any time."
    tryCatch({
      state$process <- app_start_worker(dois, run, timeout, workers)
    }, error = function(e) {
      app_set_phase(run, "stopped")
      state$phase <- "error"; state$message <- "Could not start the retrieval worker. Your saved run is retained."
    })
  }
  shiny::observeEvent(input$start, start_run(FALSE))
  shiny::observeEvent(input$resume, start_run(TRUE))
  shiny::observeEvent(input$export_saved, {
    shiny::req(state$run)
    if (identical(state$phase, "running") || !app_run_available(state$run)) return()
    meta <- app_run_meta(state$run)
    prepare(if (identical(meta$phase, "complete")) "not_processed" else "interrupted")
  })
  shiny::observeEvent(input$delete_run, {
    shiny::req(state$run)
    if (identical(state$phase, "running")) return()
    shiny::showModal(shiny::modalDialog(title = "Delete saved run?",
      "This permanently removes the local bibliography, checkpoints, downloaded files and exports for this run.",
      footer = shiny::tagList(shiny::modalButton("Cancel"),
        shiny::actionButton("confirm_delete", "Delete saved run", class = "btn-danger"))))
  })
  shiny::observeEvent(input$confirm_delete, {
    shiny::removeModal()
    shiny::req(state$run)
    if (identical(state$phase, "running") || !app_run_available(state$run)) return()
    if (unlink(state$run, recursive = TRUE, force = TRUE) != 0L) {
      shiny::showNotification("Could not delete the saved run.", type = "error"); return()
    }
    state$run <- NULL; state$inventory <- NULL; state$stage <- NULL; state$progress <- NULL
    state$phase <- "ready"; state$message <- "Saved run deleted. Start a new retrieval if needed."
    refresh_saved()
  })
  shiny::observeEvent(input$stop, {
    if (!identical(state$phase, "running")) return()
    stop_process()
    if (!is.null(state$process) && state$process$is_alive()) {
      state$message <- "Unable to stop the worker yet. Please try again."; return()
    }
    prepare("interrupted")
  })

  shiny::observe({
    if (!identical(state$phase, "running")) return()
    shiny::invalidateLater(1500, session)
    state$tick <- shiny::isolate(state$tick) + 1L
    p <- state$process
    if (is.null(p)) return()
    path <- file.path(state$run, "progress.json")
    if (file.exists(path)) {
      progress <- tryCatch(jsonlite::fromJSON(path, simplifyVector = FALSE), error = function(e) NULL)
      if (!is.null(progress)) state$progress <- progress
    }
    if (!p$is_alive()) {
      succeeded <- tryCatch({ p$get_result(); TRUE }, error = function(e) FALSE)
      prepare(if (succeeded) "not_processed" else "interrupted")
    }
  })

  output$run_state <- shiny::renderUI({
    css <- if (state$phase == "error") "state error" else if (state$phase == "stopped") "state warn" else "state"
    t$div(class = css, state$message)
  })
  metrics <- shiny::reactive({
    state$tick
    x <- state$articles
    if (is.null(x)) x <- data.frame(DOI = character())
    app_kpis(x, state$run, state$inventory)
  })
  output$metrics <- shiny::renderUI(app_kpi_cards(metrics()))
  output$progress_bar <- shiny::renderUI({
    k <- metrics()
    total <- k$valid_dois; completed <- k$completed
    percent <- if (total) round(100 * min(completed, total) / total) else 0
    t$div(t$div(class = "progress-track", t$div(class = "progress-fill", style = paste0("width:", percent, "%"))),
      t$div(class = "progress-label", completed, " / ", total, " DOIs processed"))
  })
  output$export_controls <- shiny::renderUI({
    if (is.null(state$inventory)) return(t$p("Downloads become available after retrieval finishes or is stopped."))
    t$div(class = "downloads", shiny::downloadButton("download_zip", "Download ZIP", class = "btn-primary"),
      shiny::downloadButton("download_csv", "Download CSV", class = "btn-default"))
  })
  output$preview <- shiny::renderTable({
    x <- state$articles; inv <- state$inventory
    if (!is.null(inv)) {
      preview <- inv[, c("workID", "title", "DOI", "retrieval_status_label", "filename_in_zip")]
      names(preview) <- c("Work ID", "Title", "DOI", "Retrieval status", "Filename")
      return(utils::head(preview, 30))
    }
    if (!is.null(x)) return(utils::head(x[, c("workID", "title", "DOI")], 30))
    NULL
  }, striped = TRUE, hover = TRUE, spacing = "s", na = "")
  output$preview_note <- shiny::renderText({
    if (!is.null(state$inventory)) paste(nrow(state$inventory), "inventory rows. Showing up to 30; downloads include all rows.")
    else if (!is.null(state$articles)) "Showing up to 30 uploaded records."
    else "Upload a bibliography to preview records."
  })
  output$status_notes <- shiny::renderUI({
    if (is.null(state$inventory)) return(NULL)
    t$details(open = "open", t$summary("What do the retrieval statuses mean?"),
      t$div(class = "foot", t$p("[1] All identified files were verified; other undiscovered files may still exist."),
        t$p("[2] At least one file verified; one or more discovery or download routes did not complete. This does not prove that any files are missing."),
        t$p("[3] Candidate files were identified but none could be downloaded and verified."),
        t$p("[4] No verified files or a technical failure. Absence of supplements cannot be established."),
        t$p("[5] The process stopped before completing some records; continue the saved run to finish."),
        t$p("[6] A previously downloaded file is missing or failed checksum verification. Continue the saved run to retry it.")))
  })
  output$download_csv <- shiny::downloadHandler(filename = function() "supplementary_inventory.csv",
    content = function(file) {
      shiny::req(state$stage)
      if (!file.copy(file.path(state$stage, "supplementary_inventory.csv"), file, overwrite = TRUE)) stop("CSV copy failed")
    }, contentType = "text/csv")
  output$download_zip <- shiny::downloadHandler(filename = function() "supplementary_files.zip",
    content = function(file) {
      shiny::req(state$inventory)
      if (!file.copy(file.path(state$run, "supplementary_files.zip"), file, overwrite = TRUE)) stop("ZIP copy failed")
    }, contentType = "application/zip")
}

supp_app <- function(launch.browser = TRUE, recovery_dir = app_recovery_dir()) {
  required <- c("shiny", "callr", "zip", "filelock")
  missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
  if (length(missing)) stop("Install app dependencies first: install.packages(c(",
    paste(sprintf('"%s"', missing), collapse = ", "), "))", call. = FALSE)
  old <- options(shiny.maxRequestSize = max(getOption("shiny.maxRequestSize", 0), 50 * 1024^2))
  on.exit(options(old), add = TRUE)
  dir.create(recovery_dir, recursive = TRUE, showWarnings = FALSE, mode = "0700")
  recovery_dir <- normalizePath(recovery_dir, mustWork = TRUE)
  lock <- filelock::lock(file.path(recovery_dir, ".app.lock"), timeout = 0)
  if (is.null(lock)) stop("Another suppretrieval app is already using this recovery folder.", call. = FALSE)
  on.exit(filelock::unlock(lock), add = TRUE)
  active <- FALSE
  server <- function(input, output, session) {
    if (active) {
      shiny::showNotification("Only one active browser session is supported.", type = "error", duration = NULL)
      return()
    }
    active <<- TRUE
    session$onSessionEnded(function() active <<- FALSE)
    app_server(input, output, session, recovery_dir = recovery_dir)
  }
  shiny::runApp(shiny::shinyApp(ui = app_ui(), server = server),
                host = "127.0.0.1", launch.browser = launch.browser)
}
