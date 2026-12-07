test_that("the cache path comes from the environment, then the option, then the user's data folder", {
  withr::local_envvar(ONSCHOOLS_CACHE_PATH = "")
  withr::local_options(onschools.cache_path = NULL)
  expect_equal(onschools_cache_path(), tools::R_user_dir("OnSchools", "data"))
  withr::local_options(onschools.cache_path = "from_option")
  expect_equal(onschools_cache_path(), "from_option")
  withr::local_envvar(ONSCHOOLS_CACHE_PATH = "from_env")
  expect_equal(onschools_cache_path(), "from_env")
})
