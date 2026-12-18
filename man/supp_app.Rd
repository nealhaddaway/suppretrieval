\name{supp_app}
\alias{supp_app}
\title{Launch a local Shiny app for RIS-based supplementary retrieval}
\usage{supp_app(launch.browser = TRUE)}
\arguments{\item{launch.browser}{Open the app in the user's browser.}}
\description{Launch a local single-user Shiny application. Upload an RIS
bibliography, retrieve supplements in a background R process, and download
a ZIP archive and long-format CSV containing one row per work and verified
supplementary file. Works with no retrieved files remain as single rows.}
\details{Requires the suggested packages shiny, callr and zip. Each input
record receives a workID based on its input order. Duplicate DOIs are
retrieved once and exported for each associated work. The source filename
is retained where available; unsafe characters and within-work collisions
are adjusted in the actual ZIP path. Temporary local files are removed
on normal session termination. Downloads are private; do not close the
session before exporting them. The app binds to localhost and is not
intended for public multi-user hosting.}
\value{Runs the Shiny application until stopped; returns the result of
\code{shiny::runApp()}.}
\examples{
\dontrun{
supp_app()
}
}
