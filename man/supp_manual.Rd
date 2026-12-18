\name{supp_manual}
\alias{supp_manual}
\title{Ingest user-identified supplementary URLs}
\usage{
supp_manual(doi, urls, output_dir = "supplementary-output",
  config = supp_config(), names = NULL)
}
\arguments{
\item{doi}{One DOI or DOI URL.}
\item{urls}{Public HTTPS URLs for supplementary downloads.}
\item{output_dir}{Private retrieval output directory.}
\item{config}{Configuration from \code{supp_config()}.}
\item{names}{Optional vector of expected filenames, one per URL.}
}
\description{Use the same payload validation and SHA-256 deduplication as
automatic retrieval, keeping manual provenance in separate manifests.
The supplied association with a DOI is not independently established.}
\details{Does not authenticate or bypass access restrictions. Only use URLs
you are authorised to retrieve, and retain output privately.}
\value{A list describing manual download attempts and their outcomes.}
