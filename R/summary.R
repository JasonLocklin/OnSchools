# The summary views: questions across the sources answered from one row, made from the other tables when read (nothing stored). Their
# columns and descriptions are declared in inst/spec/tables.yaml.

# The share at the standard of each assessment and subject on a school's row: results' school rows, Grade 10 first-time eligible students
# over both administrations.
HEADLINES <- c(
  g3_reading = "G3/reading", g3_writing = "G3/writing", g3_mathematics = "G3/mathematics", g6_reading = "G6/reading",
  g6_writing = "G6/writing", g6_mathematics = "G6/mathematics", g9_mathematics = "G9/mathematics", g10_literacy = "G10/literacy"
)
DEMOGRAPHIC_INDICATORS <- c(
  "low_income", "parents_no_degree", "special_education_not_gifted", "gifted", "first_language_not_english", "newcomer_not_english",
  "first_language_not_french", "newcomer_not_french"
)

school_summary_sql <- function() {
  headline <- imap_chr(HEADLINES, \(key, name) {
    parts <- str_split_1(key, "/")
    str_glue("max(met_standard_percent) filter (where assessment = '{parts[1]}' and subject = '{parts[2]}') as {name}_met_standard_percent")
  })
  shares <- str_glue("max(percent) filter (where indicator = '{DEMOGRAPHIC_INDICATORS}') as {DEMOGRAPHIC_INDICATORS}_percent")
  str_c(
    "with paired as (
      select y.school_year,
        (select max(school_year) from enrolment e where e.school_year <= y.school_year) as enrolment_year,
        (select max(school_year) from demographics d where d.school_year <= y.school_year) as demographics_year
      from (select distinct school_year from schools) y
    ),
    listed as (select school_year, board_number, board_name, school_number, school_name from schools where school_number <> 'none'),
    enrolled as (
      select p.school_year, e.* exclude (school_year) from paired p join enrolment e on e.school_year = p.enrolment_year
      where e.count_na_reason <> 'not_in_source'
    ),
    members as (select school_year, school_number from listed union select school_year, school_number from enrolled),
    headline as (
      select school_year, school_number, ", str_c(headline, collapse = ",\n "), "
      from results
      where org_level = 'school' and (assessment <> 'G10' or (eligibility = 'first_time_eligible' and administration = 'overall'))
      group by school_year, school_number
    ),
    shares as (
      select school_year, school_number, ", str_c(shares, collapse = ",\n "), "
      from demographics where org_level = 'school' group by school_year, school_number
    )
    select m.school_year,
      coalesce(nullif(d.board_number, 'none'), l.board_number, n.board_number) as board_number,
      coalesce(d.board_name, l.board_name, n.board_name) as board_name,
      m.school_number,
      coalesce(d.school_name, l.school_name, n.school_name) as school_name,
      d.school_level,
      cast(l.school_number is not null as integer) as in_eqao_results,
      cast(n.school_number is not null as integer) as in_enrolment,
      p.enrolment_year,
      n.count as enrolment_count,
      coalesce(n.count_na_reason, 'not_in_source') as enrolment_count_na_reason,
      p.demographics_year, ",
    str_c("s.", DEMOGRAPHIC_INDICATORS, "_percent", collapse = ", "), ", ",
    str_c("h.", names(HEADLINES), "_met_standard_percent", collapse = ", "), "
    from members m
    join paired p using (school_year)
    left join listed l on l.school_year = m.school_year and l.school_number = m.school_number
    left join enrolled n on n.school_year = m.school_year and n.school_number = m.school_number
    left join school_directory d on d.school_number = m.school_number
    left join shares s on s.school_year = p.demographics_year and s.school_number = m.school_number
    left join headline h on h.school_year = m.school_year and h.school_number = m.school_number"
  )
}

province_summary_sql <- function() {
  "select school_year, assessment, subject,
    case when count(*) = count(fully_participating_count) then sum(fully_participating_count)::integer end as fully_participating_count,
    case when count(*) = count(met_standard_count) then sum(met_standard_count)::integer end as met_standard_count,
    case when count(*) = count(met_standard_count) and count(*) = count(fully_participating_count)
      then round(100 * sum(met_standard_count) / sum(fully_participating_count), 1) end as met_standard_percent
  from results
  where org_level = 'province' and (assessment <> 'G10' or administration = 'overall')
  group by school_year, assessment, subject"
}

#' @rdname OnSchools-internal
#' @export
# Makes (or replaces) the summary views in the database of `con`, whose default schema holds the tables they read.
create_summary_views <- function(con) {
  views <- list(school_summary = school_summary_sql(), province_summary = province_summary_sql())
  iwalk(views, \(sql, name) DBI::dbExecute(con, str_c("create or replace view ", sql_name(name), " as ", sql)))
  invisible(names(views))
}
