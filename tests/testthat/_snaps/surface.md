# the exported functions and their arguments

    Code
      for (name in functions) cat(name, "(", arguments(name), ")\n")
    Output
      area_parents ( attributes )
      attach_lake ( con, data_dir, read_only )
      check_declared ( con, name, declaration, schema )
      check_downloads ( root, manifest, stop, folders )
      check_source_columns ( source, header, declarations )
      coded_values ( con, schema, name, columns, min_rows )
      comment_catalog ( con, dictionary, schema )
      create_summary_views ( con )
      declared_docs ( tables, declarations )
      decode_text ( bytes )
      derived_sql ( table, names )
      describe_tables ( con, table_docs, column_docs, schema )
      dictionary_for ( specs, columns )
      finding ( severity, check, where, message )
      fix_school_name ( name, school_number )
      flag ( check, bad, where, message, severity )
      has_name_error ( name )
      home ( id, table, columns, predicate, where )
      indicator_name ( stem )
      inherit_descriptions ( dict, derived )
      kv_metadata ( x )
      locate_areas ( schools, areas, id )
      missing_column_homes ( columns_by_table )
      no_findings (  )
      numbers_held_sql ( table, column, where )
      numbers_matching_sql ( predicate, stats )
      onschools_cache (  )
      onschools_cache_path (  )
      onschools_connect ( sample, dir, version )
      onschools_describe ( con, table )
      onschools_download ( version, ask )
      onschools_remove ( version )
      onschools_search ( con, text )
      onschools_tables ( con )
      open_lake ( data_dir, read_only )
      parse_text ( text )
      question_texts ( source_dictionary )
      school_years ( con, schema, name, columns )
      sql_name ( x )
      sql_text ( x )
      sum_checks ( tables, tolerant_levels )
      table_declarations ( path )
      tidy_spec ( path )
      write_release ( con, dir, tables, version, keys, board )

---

    Code
      cat(setdiff(exported, functions), sep = "\n")
    Output
      ANALYSIS_EXCLUSIONS
      ANALYSIS_HOMES
      AUDIT_TABLES
      CODED_LIMIT
      DERIVED_TABLES
      NONE
      NUMBER_VALUES
      RESULTS_KEY
      TABLE_KEYS
      WORDING_FROM

# the sample's tables, columns and types

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      assessment_totals key: school_year, assessment, eligibility, administration, language, org_level, board_number, school_number 
       school_year VARCHAR
       org_level VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       assessment VARCHAR
       eligibility VARCHAR
       administration VARCHAR
       language VARCHAR
       record_status VARCHAR
       students_registered_count INTEGER
       students_registered_count_na_reason VARCHAR
       eligible_count INTEGER
       eligible_count_na_reason VARCHAR
       questionnaire_respondents_count INTEGER
       questionnaire_respondents_count_na_reason VARCHAR 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      board_outcomes key: school_year, board_number, indicator 
       school_year VARCHAR
       org_level VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       indicator VARCHAR
       grade_9_cohort VARCHAR
       percent DOUBLE
       percent_na_reason VARCHAR
       change_points DOUBLE
       change_points_na_reason VARCHAR
       province_percent DOUBLE 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      boards key: school_year, board_number 
       school_year VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       schools INTEGER 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      demographics key: school_year, org_level, board_number, school_number, indicator 
       school_year VARCHAR
       org_level VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       indicator VARCHAR
       source VARCHAR
       population VARCHAR
       basis VARCHAR
       count INTEGER
       count_na_reason VARCHAR
       percent DOUBLE
       percent_na_reason VARCHAR
       base_count INTEGER
       base_count_na_reason VARCHAR
       board_percent DOUBLE
       province_percent DOUBLE 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      enrolment key: school_year, school_number 
       school_year VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       count INTEGER
       count_na_reason VARCHAR 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      enrolment_by_grade key: school_year, school_number, grade 
       school_year VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       grade VARCHAR
       count INTEGER
       count_na_reason VARCHAR
       grade_order INTEGER 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      levels key: school_year, assessment, eligibility, administration, language, org_level, board_number, school_number, subject, outcome 
       school_year VARCHAR
       org_level VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       assessment VARCHAR
       eligibility VARCHAR
       administration VARCHAR
       language VARCHAR
       record_status VARCHAR
       subject VARCHAR
       outcome VARCHAR
       outcome_order INTEGER
       count INTEGER
       count_na_reason VARCHAR
       percent DOUBLE
       percent_na_reason VARCHAR
       base_count INTEGER
       base_count_na_reason VARCHAR
       board_percent DOUBLE
       province_percent DOUBLE 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      levels_by_group key: school_year, assessment, eligibility, administration, language, org_level, board_number, school_number, subject, subgroup, outcome 
       school_year VARCHAR
       org_level VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       assessment VARCHAR
       eligibility VARCHAR
       administration VARCHAR
       language VARCHAR
       record_status VARCHAR
       subject VARCHAR
       group_type VARCHAR
       subgroup VARCHAR
       outcome VARCHAR
       outcome_order INTEGER
       count INTEGER
       count_na_reason VARCHAR
       percent DOUBLE
       percent_na_reason VARCHAR
       base_count INTEGER
       base_count_na_reason VARCHAR
       all_students_percent DOUBLE
       board_percent DOUBLE
       province_percent DOUBLE 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      participation key: school_year, assessment, eligibility, administration, language, org_level, board_number, school_number, subject, status 
       school_year VARCHAR
       org_level VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       assessment VARCHAR
       eligibility VARCHAR
       administration VARCHAR
       language VARCHAR
       record_status VARCHAR
       subject VARCHAR
       status VARCHAR
       count INTEGER
       count_na_reason VARCHAR
       percent DOUBLE
       percent_na_reason VARCHAR
       base_count INTEGER
       base_count_na_reason VARCHAR
       met_standard_percent DOUBLE
       met_standard_percent_na_reason VARCHAR
       board_percent DOUBLE
       province_percent DOUBLE 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      profile key: school_year, assessment, eligibility, administration, language, org_level, board_number, school_number, subject, characteristic, category 
       school_year VARCHAR
       org_level VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       assessment VARCHAR
       eligibility VARCHAR
       administration VARCHAR
       language VARCHAR
       record_status VARCHAR
       subject VARCHAR
       characteristic VARCHAR
       category VARCHAR
       count INTEGER
       count_na_reason VARCHAR
       percent DOUBLE
       percent_na_reason VARCHAR
       base_count INTEGER
       base_count_na_reason VARCHAR
       board_percent DOUBLE
       province_percent DOUBLE 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      province_summary key: school_year, assessment, subject 
       school_year VARCHAR
       assessment VARCHAR
       subject VARCHAR
       fully_participating_count INTEGER
       met_standard_count INTEGER
       met_standard_percent DOUBLE 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      questionnaire key: school_year, assessment, eligibility, administration, language, org_level, board_number, school_number, subject, question, response 
       school_year VARCHAR
       org_level VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       assessment VARCHAR
       eligibility VARCHAR
       administration VARCHAR
       language VARCHAR
       record_status VARCHAR
       subject VARCHAR
       question VARCHAR
       question_text VARCHAR
       response VARCHAR
       response_order INTEGER
       count INTEGER
       count_na_reason VARCHAR
       percent DOUBLE
       percent_na_reason VARCHAR
       base_count INTEGER
       base_count_na_reason VARCHAR
       board_percent DOUBLE
       province_percent DOUBLE 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      results key: school_year, assessment, eligibility, administration, language, org_level, board_number, school_number, subject 
       school_year VARCHAR
       org_level VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       assessment VARCHAR
       eligibility VARCHAR
       administration VARCHAR
       language VARCHAR
       record_status VARCHAR
       subject VARCHAR
       registered_count INTEGER
       registered_count_na_reason VARCHAR
       fully_participating_count INTEGER
       fully_participating_count_na_reason VARCHAR
       fully_participating_percent DOUBLE
       fully_participating_percent_na_reason VARCHAR
       met_standard_count INTEGER
       met_standard_count_na_reason VARCHAR
       met_standard_percent DOUBLE
       met_standard_percent_na_reason VARCHAR
       board_met_standard_percent DOUBLE
       board_fully_participating_percent DOUBLE
       province_met_standard_percent DOUBLE
       province_fully_participating_percent DOUBLE 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      results_by_group key: school_year, assessment, eligibility, administration, language, org_level, board_number, school_number, subject, subgroup 
       school_year VARCHAR
       org_level VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       assessment VARCHAR
       eligibility VARCHAR
       administration VARCHAR
       language VARCHAR
       record_status VARCHAR
       subject VARCHAR
       group_type VARCHAR
       subgroup VARCHAR
       fully_participating_count INTEGER
       fully_participating_count_na_reason VARCHAR
       met_standard_count INTEGER
       met_standard_count_na_reason VARCHAR
       met_standard_percent DOUBLE
       met_standard_percent_na_reason VARCHAR
       all_students_met_standard_percent DOUBLE
       board_met_standard_percent DOUBLE
       province_met_standard_percent DOUBLE 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      school_child_care key: school_number, licence_number 
       as_of_date DATE
       licence_number VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       site_name VARCHAR
       program_type VARCHAR
       offers_full_day INTEGER
       offers_half_day INTEGER
       offers_extended_hours INTEGER
       offers_flexible_hours INTEGER
       offers_before_school INTEGER
       offers_after_school INTEGER
       offers_overnight INTEGER
       offers_weekend INTEGER
       offers_na_reason VARCHAR
       licence_status VARCHAR
       service_language VARCHAR
       street_number VARCHAR
       street_name VARCHAR
       street_type VARCHAR
       city VARCHAR
       postal_code VARCHAR 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      school_directory key: school_number 
       board_number VARCHAR
       board_name VARCHAR
       board_type VARCHAR
       region VARCHAR
       board_language VARCHAR
       school_number VARCHAR
       in_ministry_directory INTEGER
       in_eqao_results INTEGER
       school_name VARCHAR
       school_name_as_published VARCHAR
       school_type VARCHAR
       school_special_condition VARCHAR
       school_level VARCHAR
       school_language VARCHAR
       grade_range VARCHAR
       offers_fsl_core INTEGER
       offers_fsl_extended INTEGER
       offers_fsl_immersion INTEGER
       offers_fsl_na_reason VARCHAR
       opened_date DATE
       street VARCHAR
       building_suite VARCHAR
       po_box VARCHAR
       municipality VARCHAR
       city VARCHAR
       postal_code VARCHAR
       fsa VARCHAR
       da_uid VARCHAR
       ct_uid VARCHAR
       csd_uid VARCHAR
       cd_uid VARCHAR
       pr_uid VARCHAR
       phone VARCHAR
       fax VARCHAR
       school_website VARCHAR
       board_website VARCHAR
       latitude DOUBLE
       longitude DOUBLE
       as_of_date DATE
       contact_list_na_reason VARCHAR 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      school_summary key: school_year, school_number 
       school_year VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       school_level VARCHAR
       in_eqao_results INTEGER
       in_enrolment INTEGER
       enrolment_year VARCHAR
       enrolment_count INTEGER
       enrolment_count_na_reason VARCHAR
       demographics_year VARCHAR
       low_income_percent DOUBLE
       parents_no_degree_percent DOUBLE
       special_education_not_gifted_percent DOUBLE
       gifted_percent DOUBLE
       first_language_not_english_percent DOUBLE
       newcomer_not_english_percent DOUBLE
       first_language_not_french_percent DOUBLE
       newcomer_not_french_percent DOUBLE
       g3_reading_met_standard_percent DOUBLE
       g3_writing_met_standard_percent DOUBLE
       g3_mathematics_met_standard_percent DOUBLE
       g6_reading_met_standard_percent DOUBLE
       g6_writing_met_standard_percent DOUBLE
       g6_mathematics_met_standard_percent DOUBLE
       g9_mathematics_met_standard_percent DOUBLE
       g10_literacy_met_standard_percent DOUBLE 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      schools key: school_year, board_number, school_number 
       school_year VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR 

---

    Code
      cat(entry$table, "key:", entry$key, "\n", paste(columns$column, columns$type,
      collapse = "\n "), "\n")
    Output
      shsm_programs key: school_year, school_number, sector 
       school_year VARCHAR
       board_number VARCHAR
       board_name VARCHAR
       school_number VARCHAR
       school_name VARCHAR
       sector VARCHAR
       years_running INTEGER 

