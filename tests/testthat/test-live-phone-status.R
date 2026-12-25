library(testthat)

make_rpv_response <- function(payload, status = 200L) {
  body <- jsonlite::toJSON(payload, auto_unbox = TRUE, null = "null")
  structure(
    list(
      url = "https://api.realvalidation.com/rpvWebService/Turbo.php",
      status_code = status,
      headers = list(`content-type` = "application/json"),
      all_headers = list(),
      cookies = structure(list(), class = "set_cookies"),
      content = charToRaw(body),
      times = numeric()
    ),
    class = "response"
  )
}

test_that("mysterycall_live_phone_status requires a token", {
  expect_error(
    mysterycall_live_phone_status("303-555-1212", token = ""),
    "`token` is required",
    fixed = TRUE
  )
  expect_error(
    mysterycall_live_phone_status("303-555-1212", token = NA_character_),
    "`token` is required",
    fixed = TRUE
  )
})

test_that("mysterycall_live_phone_status validates argument types", {
  expect_error(
    mysterycall_live_phone_status(1234567890, token = "t"),
    "`phone` must be a character vector",
    fixed = TRUE
  )
  expect_error(
    mysterycall_live_phone_status("303-555-1212", token = "t", pause = -1),
    "`pause` must be a single non-negative number",
    fixed = TRUE
  )
})

test_that("invalid-format numbers are never sent to the API", {
  get_called <- FALSE

  with_mocked_bindings(
    GET = function(...) {
      get_called <<- TRUE
      stop("GET should not be called for invalid formats")
    },
    .package = "httr",
    code = {
      result <- mysterycall_live_phone_status(
        c(NA, "CALL-NOW", "555-1212"),
        token = "test-token"
      )
    }
  )

  expect_false(get_called)
  expect_equal(result$rpv_status, rep("invalid_format", 3L))
  expect_true(all(is.na(result$phone_clean)))
  expect_true(all(is.na(result$rpv_connected)))
})

test_that("a connected mobile number is parsed into the status contract", {
  requested <- NULL

  with_mocked_bindings(
    GET = function(url, query, ...) {
      requested <<- query
      expect_equal(url, "https://api.realvalidation.com/rpvWebService/Turbo.php")
      make_rpv_response(list(
        status = "connected",
        iscell = "Y",
        carrier = "Verizon Wireless",
        error_text = ""
      ))
    },
    .package = "httr",
    code = {
      result <- mysterycall_live_phone_status("(303) 555-1212", token = "tok")
    }
  )

  expect_equal(requested$phone, "3035551212")
  expect_equal(requested$token, "tok")
  expect_equal(requested$output, "json")
  expect_equal(result$phone_clean, "3035551212")
  expect_equal(result$rpv_status, "connected")
  expect_true(result$rpv_connected)
  expect_equal(result$rpv_line_type, "mobile")
  expect_equal(result$rpv_carrier, "Verizon Wireless")
  expect_true(is.na(result$rpv_error))
})

test_that("disconnected and inconclusive statuses map correctly", {
  statuses <- c("disconnected-75", "unreachable", "connected")
  idx <- 0L

  with_mocked_bindings(
    GET = function(...) {
      idx <<- idx + 1L
      make_rpv_response(list(status = statuses[[idx]], iscell = "N", carrier = "AT&T"))
    },
    .package = "httr",
    code = {
      result <- mysterycall_live_phone_status(
        c("303-555-0001", "303-555-0002", "303-555-0003"),
        token = "tok"
      )
    }
  )

  expect_equal(result$rpv_status, c("disconnected-75", "unreachable", "connected"))
  expect_equal(result$rpv_connected, c(FALSE, NA, TRUE))
  expect_equal(result$rpv_line_type, rep("landline", 3L))
})

test_that("an RPV ERROR status captures error_text", {
  with_mocked_bindings(
    GET = function(...) {
      make_rpv_response(list(status = "ERROR", error_text = "invalid token", iscell = ""))
    },
    .package = "httr",
    code = {
      result <- mysterycall_live_phone_status("303-555-1212", token = "bad")
    }
  )

  expect_equal(result$rpv_status, "error")
  expect_true(is.na(result$rpv_connected))
  expect_true(is.na(result$rpv_line_type))
  expect_equal(result$rpv_error, "invalid token")
})

test_that("a non-200 HTTP response is reported as api_error", {
  with_mocked_bindings(
    GET = function(...) make_rpv_response(list(message = "forbidden"), status = 403L),
    .package = "httr",
    code = {
      result <- mysterycall_live_phone_status("303-555-1212", token = "tok")
    }
  )

  expect_equal(result$rpv_status, "api_error")
  expect_true(is.na(result$rpv_connected))
  expect_equal(result$rpv_error, "HTTP 403")
})

test_that("a transport error is caught per number", {
  with_mocked_bindings(
    GET = function(...) stop("connection reset"),
    .package = "httr",
    code = {
      result <- mysterycall_live_phone_status("303-555-1212", token = "tok")
    }
  )

  expect_equal(result$rpv_status, "api_error")
  expect_match(result$rpv_error, "connection reset")
})

test_that("output shape is stable for zero-length input", {
  result <- mysterycall_live_phone_status(character(0L), token = "tok")

  expect_s3_class(result, "data.frame")
  expect_equal(nrow(result), 0L)
  expect_identical(
    names(result),
    c("phone", "phone_clean", "rpv_status", "rpv_connected",
      "rpv_line_type", "rpv_carrier", "rpv_error")
  )
})

test_that("a leading country code is stripped before the lookup", {
  requested <- NULL

  with_mocked_bindings(
    GET = function(url, query, ...) {
      requested <<- query
      make_rpv_response(list(status = "connected", iscell = "N"))
    },
    .package = "httr",
    code = {
      result <- mysterycall_live_phone_status("1 (303) 555-1212", token = "tok")
    }
  )

  expect_equal(requested$phone, "3035551212")
  expect_equal(result$phone_clean, "3035551212")
})

test_that("live RPV lookups are opt-in only", {
  skip_if(Sys.getenv("MYSTERYCALL_RPV_LIVE_TEST") != "true")

  token <- Sys.getenv("REALPHONEVALIDATION_TOKEN")
  test_number <- Sys.getenv("MYSTERYCALL_RPV_TEST_NUMBER")
  skip_if(!nzchar(token), "REALPHONEVALIDATION_TOKEN is not set")
  skip_if(!nzchar(test_number), "MYSTERYCALL_RPV_TEST_NUMBER is not set")

  result <- mysterycall_live_phone_status(test_number, token = token)

  expect_equal(nrow(result), 1L)
  expect_true(is.character(result$rpv_status))
})
