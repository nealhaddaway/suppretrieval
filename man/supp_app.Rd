\name{supp_app}
\alias{supp_app}
\title{Launch a local Shiny app for RIS-based supplementary retrieval}
\usage{supp_app(launch.browser = TRUE, recovery_dir = app_recovery_dir())}
\arguments{\item{launch.browser}{Open the app in the user's browser.}
\item{recovery_dir}{Private persistent local directory for saved runs; defaults to the package user data directory.}}
\description{Launch a local single-user Shiny application. Upload an RIS
bibliography, retrieve supplements in a background R process, and download
a ZIP archive and long-format CSV containing one row per work and verified
supplementary file. Works with no retrieved files remain as single rows.}
\details{Requires the suggested packages shiny, callr, zip and filelock. Each input
record receives a workID based on its input order. Duplicate DOIs are
retrieved once and exported for each associated work. The source filename
is retained where available; unsafe characters and within-work collisions
are adjusted in the actual ZIP path. Runs and verified files remain in the recovery directory until explicitly deleted. Open a saved run or upload the identical RIS to continue, export partial results, or start a separate new run. Valid completed DOI checkpoints are reused; interrupted or invalid checkpoints are retried using the original settings. Downloads are private. The app binds to localhost and is not
intended for public multi-user hosting.}
\value{Runs the Shiny application until stopped; returns the result of
\code{shiny::runApp()}.}
\examples{
\dontrun{
supp_app()
}
}
