\name{normalise_doi}
\alias{normalise_doi}
\title{Normalise DOI identifiers}
\usage{normalise_doi(x)}
\arguments{\item{x}{Character vector of bare DOIs or DOI URLs.}}
\description{Trim whitespace, remove DOI URL prefixes, decode URL escapes and
lowercase. Invalid DOI syntax yields NA. Does not verify DOI registration.}
\value{Character vector of the same length.}
\examples{
normalise_doi(c("https://doi.org/10.1371/journal.pone.0309442", "bad"))
}
