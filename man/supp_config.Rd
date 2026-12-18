\name{supp_config}
\alias{supp_config}
\title{Configure supplementary retrieval}
\usage{
supp_config(timeout = 25, retries = 2L, max_bytes = 100 * 1024^2,
  email = Sys.getenv("SUPP_CONTACT_EMAIL"),
  elsevier_key = Sys.getenv("SCOPUS_API_TOKEN"),
  elsevier_insttoken = Sys.getenv("SCOPUS_INSTTOKEN"),
  providers = c("crossref", "epmc", "figshare", "datacite",
    "elsevier", "publisher", "fulltext"), pdf_dir = NULL)
}
\arguments{
\item{timeout}{Per-request timeout in seconds.}
\item{retries}{Maximum request attempts.}
\item{max_bytes}{Maximum accepted payload size in bytes; checked after download.}
\item{email}{Optional contact email for API requests.}
\item{elsevier_key}{Optional authorised Elsevier API key.}
\item{elsevier_insttoken}{Optional authorised Elsevier institutional token.}
\item{providers}{Character vector of enabled discovery routes.}
\item{pdf_dir}{Optional local directory of PDFs named by SHA-256 of the
normalised DOI, followed by .pdf. Requires pdftotext.}
}
\description{Construct configuration without making network requests.}
\value{A configuration list. Keep it private because it may contain credentials.}
\examples{
cfg <- supp_config(timeout = 15, retries = 1)
}
