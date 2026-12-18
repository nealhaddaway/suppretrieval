\name{supp_discover}
\alias{supp_discover}
\title{Discover supplementary candidates without saving payloads}
\usage{supp_discover(doi, config = supp_config())}
\arguments{
\item{doi}{One DOI or DOI URL.}
\item{config}{Configuration from \code{supp_config()}.}
}
\description{Query public provider metadata and article pages for possible
supplementary files. No candidate files are persistently downloaded.
Candidates are not yet verified as valid supplementary payloads.}
\value{A list of candidates and route diagnostics. URLs may be sensitive.}
\examples{
\dontrun{
supp_discover("10.1371/journal.pone.0309442")
}
}
