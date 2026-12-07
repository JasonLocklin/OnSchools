# A small release written from an in-memory database: two tables and their dictionary.
local_release <- function(env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
  withr::defer(DBI::dbDisconnect(con), envir = env)
  DBI::dbExecute(con, "create table results as select * from (values
    ('B1', 'school', 70.0::double), ('B2', 'school', 60.0::double), (null, 'province', 65.0::double))
    t(board_number, org_level, met_standard_percent)")
  DBI::dbExecute(con, "create table boards as select * from (values ('B1', 'One'), ('B2', 'Two')) t(board_number, board_name)")
  DBI::dbExecute(con, "create table dictionary as select * from (values
    ('results', 'table', 'One row per organization.', null, null),
    ('results', 'table', 'One row per organization.', 'board_number', 'The board.'),
    ('results', 'table', 'One row per organization.', 'met_standard_percent', 'Share at the standard.'),
    ('boards', 'table', 'One row per board.', 'board_name', 'Its name.')) t(name, kind, description, column_name, column_description)")
  list(con = con, dir = dir)
}
