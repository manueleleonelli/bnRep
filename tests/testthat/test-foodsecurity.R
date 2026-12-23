find_pkg_root <- function() {
  candidates <- c(".", "../..")
  for (path in candidates) {
    if (file.exists(file.path(path, "DESCRIPTION"))) {
      return(normalizePath(path, winslash = "/", mustWork = TRUE))
    }
  }
  NULL
}

load_foodsecurity_fixture <- function() {
  root <- find_pkg_root()
  env <- new.env(parent = emptyenv())
  if (!is.null(root) && file.exists(file.path(root, "data", "foodsecurity.rda"))) {
    load(file.path(root, "data", "foodsecurity.rda"), envir = env)
    load(file.path(root, "data", "bnRep_summary.rda"), envir = env)
    return(list(
      foodsecurity = env$foodsecurity,
      summary = env$bnRep_summary,
      root = root
    ))
  }
  utils::data("foodsecurity", package = "bnRep", envir = env)
  utils::data("bnRep_summary", package = "bnRep", envir = env)
  list(
    foodsecurity = env$foodsecurity,
    summary = env$bnRep_summary,
    root = NULL
  )
}

test_that("foodsecurity is a Gaussian Bayesian network and documented as Gaussian", {
  fixture <- load_foodsecurity_fixture()
  bn <- fixture$foodsecurity
  summary_row <- fixture$summary[fixture$summary$Name == "foodsecurity", ]

  expect_s3_class(bn, "bn.fit")
  expect_s3_class(bn, "bn.fit.gnet")
  expect_true(all(vapply(bn, function(node) {
    inherits(node, "bn.fit.gnode") &&
      is.numeric(node$coefficients) &&
      is.numeric(node$sd) &&
      is.null(node$prob)
  }, logical(1))))

  expect_equal(nrow(summary_row), 1L)
  expect_equal(as.character(summary_row$Type), "Gaussian")

  if (!is.null(fixture$root)) {
    r_doc_path <- file.path(fixture$root, "R", "foodsecurity.R")
    rd_doc_path <- file.path(fixture$root, "man", "foodsecurity.Rd")
    r_doc <- paste(readLines(r_doc_path, warn = FALSE), collapse = "\n")
    rd_doc <- paste(readLines(rd_doc_path, warn = FALSE), collapse = "\n")

    expect_match(r_doc, "A Gaussian Bayesian network", fixed = TRUE)
    expect_false(grepl("discrete Bayesian network", r_doc, ignore.case = TRUE))
    expect_match(r_doc, "@keywords GBN", fixed = TRUE)

    expect_match(rd_doc, "A Gaussian Bayesian network", fixed = TRUE)
    expect_false(grepl("discrete Bayesian network", rd_doc, ignore.case = TRUE))
    expect_match(rd_doc, "\\keyword{GBN}", fixed = TRUE)
    expect_length(tools::checkRd(rd_doc_path), 0L)
  } else {
    rd_db <- tools::Rd_db("bnRep")
    rd_text <- paste(as.character(rd_db[["foodsecurity.Rd"]]), collapse = "")
    expect_match(rd_text, "A Gaussian Bayesian network", fixed = TRUE)
    expect_false(grepl("discrete Bayesian network", rd_text, ignore.case = TRUE))
  }
})
