\name{supp_progress}
\alias{supp_progress}
\alias{supp_report}
\title{Inspect retrieval progress and generate an inventory}
\usage{
supp_progress(output_dir = "supplementary-output")
supp_report(output_dir = "supplementary-output", file = NULL)
}
\arguments{
\item{output_dir}{Private retrieval output directory.}
\item{file}{Optional CSV path; NULL returns only the data frame.}
}
\description{Read the most recent batch progress manifest or produce a
per-DOI inventory using the latest automatic attempt and all manual attempts.
Report file counts only after SHA-256 verification and deduplication.}
\details{Automatic statuses describe the last automatic attempt even after
manual recovery. Only filenames and provider names, not download URLs or
credentials, appear in the inventory. Check permissions before sharing it.}
\value{A list for progress; a data frame for the inventory.}
\examples{
supp_report(tempdir())
}
