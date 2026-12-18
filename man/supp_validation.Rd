\name{supp_validation}
\alias{supp_validation}
\title{Historical open-access validation benchmark}
\usage{supp_validation()}
\description{Return the open-access-only metadata subset of a manually
assessed 30-DOI livestock umbrella-review holdout. Includes expected file
counts, earlier V2 and V3 replay outcomes, filenames, OA evidence and
adjudication notes. V3 is a replay, not an independent validation.}
\value{A data frame. Missing expected counts indicate unassessable availability.}
\examples{
v <- supp_validation()
p <- subset(v, !is.na(expected_payloads) & expected_payloads > 0)
sum(p$v3_matched_payloads) / sum(p$expected_payloads)
mean(p$v3_matched_payloads / p$expected_payloads >= 0.8)
}
