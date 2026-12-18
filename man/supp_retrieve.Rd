\name{supp_retrieve}
\alias{supp_retrieve}
\alias{supp_batch}
\alias{supp_resume}
\title{Retrieve supplementary files by DOI}
\usage{
supp_retrieve(doi, output_dir = "supplementary-output",
  config = supp_config(), retry = FALSE)
supp_batch(dois, output_dir = "supplementary-output",
  config = supp_config(), retry = FALSE, workers = 1L)
supp_resume(dois, output_dir = "supplementary-output",
  config = supp_config(), retry = FALSE, workers = 1L)
}
\arguments{
\item{doi}{One DOI or DOI URL.}
\item{dois}{Vector of DOI identifiers; invalid and duplicate entries are tracked.}
\item{output_dir}{Private output directory.}
\item{config}{Configuration from \code{supp_config()}.}
\item{retry}{Repeat discovery for a completed DOI; reuse eligible verified files.}
\item{workers}{Parallel DOI workers on Unix-like systems; Windows uses sequential execution.}
}
\description{Use provider metadata and explicit supplementary-file links to
discover, download, validate and checkpoint files. Batch execution updates a
progress manifest and resumes verified, completed DOI checkpoints.}
\details{All network requests are opt-in via these functions. No filenames
need be provided. An unresolved route or no discovery does not establish
that supplementary files do not exist. The file validation is not a malware
scan. Avoid concurrent independent runs writing to the same output directory.
Downloaded material must remain private unless redistribution is permitted.}
\value{For one DOI, a list of candidates, diagnostics, downloads and status.
For batch or resume, the final run progress manifest as a list.}
\examples{
\dontrun{
out <- file.path(tempdir(), "supplements")
supp_retrieve("10.1371/journal.pone.0309442", out)
supp_batch(supp_validation()$doi[1:3], out)
supp_resume(supp_validation()$doi[1:3], out)
}
}
