# School names as the Ministry publishes them carry a few kinds of error:
# - a type word written twice ("Catholic Catholic", "School School")
# - a type's short form then its long form ("PS Public School", "Sec Sch Catholic School"), where the school's type is appended to a
#   name that already ends in it
# - a missing parenthesis, or a missing space before one.
# The build fixes them with the table inst/manifest/school_name_fixes.csv and keeps the published spelling beside the fixed one
# (`*_as_published`). It stops when a name still has such an error.
#
# A fixed name is the school's own, from its website where the website names it. Otherwise it is the Ministry's name with the repeat or the
# cut removed. A record for one grade span of a school keeps that span in its name ("Centennial Secondary School - Elementary"). A fix
# applies only while the published name is exactly the one in the table: when the Ministry corrects a name, its row stops applying (and can
# be removed).

school_name_fixes <- function() {
  path <- system.file("manifest", "school_name_fixes.csv", package = "OnSchools", mustWork = TRUE)
  utils::read.csv(path, colClasses = "character", encoding = "UTF-8")
}

#' @rdname OnSchools-internal
#' @export
# The name with runs of spaces squashed and its fix applied (school_number: the Ministry's six digits).
fix_school_name <- function(name, school_number) {
  fixes <- school_name_fixes()
  squished <- str_squish(name)
  fixed <- fixes$fixed_name[match(
    str_c(school_number, "\r", squished),
    str_c(
      fixes$school_number,
      "\r",
      fixes$published_name
    )
  )]
  coalesce(fixed, squished)
}

type_words <- c(
  "School",
  "Catholic",
  "Public",
  "Middle",
  "Elementary",
  "Secondary",
  "Intermediate",
  "High",
  "Junior",
  "Senior",
  "Alternative",
  "Community",
  "Collegiate",
  "Academy",
  "Institute"
)
# TRUE for a name with an error of the kinds above: a type word twice in a row, a short form followed by its own long form, unbalanced
# parentheses, or "(" with no space before it.
#' @rdname OnSchools-internal
#' @export
has_name_error <- function(name) {
  doubled <- regex(
    str_c("\\b(", str_c(type_words, collapse = "|"), ")\\s+\\1\\b"),
    ignore_case = TRUE
  )
  short_then_long <- regex(str_c(
    "\\b(Sch\\b.*\\bSchool|Sec\\b.*\\bSecondary|Elem\\b.*\\bElementary|Cath\\b.*\\bCatholic|Pub\\b.*\\bPublic|",
    "P\\.?S\\.?\\s+Public School|S\\.?S\\.?\\s+Secondary School|C\\.?S\\.?\\s+Catholic School|H\\.?S\\.?\\s+High School)\\b"
  ))
  # a phrase written twice ("Public School Public School"), or a type phrase appended after one ("School Secondary School")
  repeated <- regex("\\b(\\w+(?:\\s+\\w+){1,3})\\s+\\1\\b", ignore_case = TRUE)
  appended <- regex(str_c(
    "\\bSchool (Public|Secondary|High|Middle|Separate|Intermediate) School\\b|",
    "\\bElementary School (Public|Middle|Elementary)\\b"
  ))
  str_detect(name, doubled) |
    str_detect(name, repeated) |
    str_detect(name, appended) |
    str_detect(name, short_then_long) |
    str_count(name, fixed("(")) != str_count(name, fixed(")")) |
    str_detect(name, "\\S\\(")
}
