context("Login")

testthat::test_that("login() works", {
  vcr::use_cassette("login", {
    expect_error(login("test", "test", env = "staging"), "Unauthorized")
  })
})

testthat::test_that("login() targets the requested env and defaults to production", {
  orig_token <- Sys.getenv("EDI_TOKEN")
  orig_auth <- Sys.getenv("AUTH_TOKEN")
  on.exit({
    if (orig_token == "") Sys.unsetenv("EDI_TOKEN") else Sys.setenv(EDI_TOKEN = orig_token)
    if (orig_auth == "") Sys.unsetenv("AUTH_TOKEN") else Sys.setenv(AUTH_TOKEN = orig_auth)
  })

  captured_urls <- character(0)
  testthat::local_mocked_bindings(
    GET = function(url, ...) {
      captured_urls <<- c(captured_urls, url)
      list()
    },
    stop_for_status = function(x) NULL,
    cookies = function(x) {
      data.frame(
        name = c("edi-token", "auth-token"),
        value = c("mock_edi_tok", "mock_auth_tok"),
        stringsAsFactors = FALSE
      )
    },
    .package = "httr"
  )

  login("test_user", "test_pass")
  login("test_user", "test_pass", env = "staging")
  login("test_user", "test_pass", env = "development")

  expect_equal(
    captured_urls,
    c(
      "https://pasta.lternet.edu/package/eml",
      "https://pasta-s.lternet.edu/package/eml",
      "https://pasta-d.lternet.edu/package/eml"
    )
  )
  expect_equal(Sys.getenv("EDI_TOKEN"), "mock_edi_tok")
  expect_equal(Sys.getenv("AUTH_TOKEN"), "mock_auth_tok")
})

testthat::test_that("login() reads optional env from config file", {
  orig_token <- Sys.getenv("EDI_TOKEN")
  orig_auth <- Sys.getenv("AUTH_TOKEN")
  on.exit({
    if (orig_token == "") Sys.unsetenv("EDI_TOKEN") else Sys.setenv(EDI_TOKEN = orig_token)
    if (orig_auth == "") Sys.unsetenv("AUTH_TOKEN") else Sys.setenv(AUTH_TOKEN = orig_auth)
  })

  captured_urls <- character(0)
  testthat::local_mocked_bindings(
    GET = function(url, ...) {
      captured_urls <<- c(captured_urls, url)
      list()
    },
    stop_for_status = function(x) NULL,
    cookies = function(x) {
      data.frame(name = "edi-token", value = "cfg_tok", stringsAsFactors = FALSE)
    },
    .package = "httr"
  )

  cfg_staging <- tempfile(fileext = ".txt")
  on.exit(unlink(cfg_staging), add = TRUE)
  writeLines(c("userId = my_user", "userPass = my_pass", "env = staging"), cfg_staging)
  login(config = cfg_staging)

  cfg_default <- tempfile(fileext = ".txt")
  on.exit(unlink(cfg_default), add = TRUE)
  writeLines(c("userId = steven", "userPass = my_env_pass"), cfg_default)
  login(config = cfg_default)

  expect_equal(
    captured_urls,
    c(
      "https://pasta-s.lternet.edu/package/eml",
      "https://pasta.lternet.edu/package/eml"
    )
  )
})

testthat::test_that("login() validates env argument", {
  expect_error(
    login(key = "test_key", env = "invalid"),
    "Invalid 'env'"
  )
})
