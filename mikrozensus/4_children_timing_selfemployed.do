********************************************************************************
*** Mikrozensus 2018: children and timing of self-employment
********************************************************************************
*** Data:          Mikrozensus 2018, Remote SUF
*** Do-file:       4_children_timing_selfemployed.do (called by 0_master.do)
*** Created:       11 December 2026
*** Last updated:  11 December 2026
*** Author:        Amelie Grosenick
***
*** PURPOSE
***   When did the self-employed start their current self-employment (year, age,
***   relative to the birth of the first child), and how likely are men and
***   women to have children by employment group (solo SE, SE with employees,
***   employees). Always by gender (male, female, both), unweighted and
***   weighted (EF952).
***
***   Limits of the data (cross-section):
***   - Start of the CURRENT activity only (EF127/EF128), not the first
***     self-employment ever; no information on business founding.
***   - Employment status is measured in 2018, not at the time of the births.
***   - Births (EF618/EF619) are asked of women only. For men (and as a second
***     measure for women) only own children living in the household are seen;
***     children who moved out are missing, mainly from age 45 on.
***   - First child = oldest own child in the household; used for the timing
***     only if that child is < 18.
***
*** STRUCTURE
***   1) Start of the current self-employment: years in activity, age at start
***   2) Start relative to the birth of the first child
***   3) Births of women (EF618 / EF619): any child, 2+ and 3+ given 1+
***   4) Own children in the household (men and women)
***   5) Age at birth of the first child (oldest own child in the household)
***
*** INPUT DATA:    $data_clean/mz2018_prep.dta (from 1_prep.do)
*** OUTPUT DATA:   none
***
*** OUTPUT FOR RELEASE
***   $exp/mz_4_children_timing.xlsx, one sheet per table (see sheet "readme").
***   Check cells with small N.
********************************************************************************

* Load data
use "$data_clean/mz2018_prep.dta", clear

* output file (deleted first so that no old sheets remain)
global file4 "$exp/mz_4_children_timing.xlsx"
capture erase "$file4"
mz_readme, file("$file4")


// *****************************************************************************
// 1) start of the current self-employment
// *****************************************************************************

// start year: how many years ago

tab years_actgroup gender if sample_se == 1, col
mz_share years_actgroup if sample_se == 1, by(selfemp_emp) w(w_main) file("$file4") sheet("1a_se_yearsact_emp")

// age at start

tabstat age_start if sample_se == 1, by(gender) stat(n mean p50)
mz_mean age_start years_act if sample_se == 1, by(selfemp_emp) w(w_main) file("$file4") sheet("1b_se_agestart_emp")
mz_share age_startgroup if sample_se == 1, by(selfemp_emp) w(w_main) file("$file4") sheet("1c_se_agestartgroup_emp")

// age at start, only SE that started in the last 5 years (closer to an entry)

mz_mean age_start if sample_se == 1 & years_act <= 4, by(selfemp_emp) w(w_main) file("$file4") sheet("1d_se_agestart_recent")


// *****************************************************************************
// 2) start relative to the birth of the first child
// *****************************************************************************

tab se_timing gender if sample_se == 1, col
mz_share se_timing if sample_se == 1, w(w_main) file("$file4") sheet("2a_se_timing")
mz_share se_timing if sample_se == 1, by(selfemp_emp) w(w_main) file("$file4") sheet("2b_se_timing_emp")
mz_share se_timing if sample_se == 1, by(agegroup) w(w_main) file("$file4") sheet("2c_se_timing_age")

// years between birth of the first child and start (negative: SE before the child)

tabstat se_minus_birth, by(gender) stat(n mean p50)
mz_mean se_minus_birth if sample_se == 1, by(selfemp_emp) w(w_main) file("$file4") sheet("2d_se_minus_birth_emp")
mz_share se_minus_birth if sample_se == 1 & inrange(se_minus_birth, -10, 10), w(w_main) file("$file4") sheet("2e_se_minus_birth_dist")

// mean income by timing (also in 2_descriptives, sheets 5k / 5l)

mz_mean inc_net if sample_se == 1, by(selfemp_emp se_timing) w(w_main) file("$file4") sheet("2f_se_inc_emp_timing")


// *****************************************************************************
// 3) births of women (EF618 / EF619)
// *****************************************************************************

/* ever_birth: woman has given birth; birth2 / birth3: 2+ / 3+ births given 1+;
   birth3_2: 3+ given 2+. Age 40-49 is close to completed fertility. */

tab births_cat empgroup if sample_emp == 1 & gender == 2, col
mz_mean ever_birth n_births birth2 birth3 birth3_2 if sample_emp == 1 & empgroup <= 3, ///
	by(empgroup) w(w_main) file("$file4") sheet("3a_births_empgroup")
mz_mean ever_birth n_births birth2 birth3 birth3_2 if sample_emp == 1 & empgroup <= 3, ///
	by(agegroup empgroup) w(w_main) file("$file4") sheet("3b_births_age_empgroup")
mz_share births_cat if sample_emp == 1 & empgroup <= 3 & inrange(age, 40, 49), ///
	by(empgroup) w(w_main) file("$file4") sheet("3c_births_cat_4049")


// *****************************************************************************
// 4) own children in the household (men and women)
// *****************************************************************************

/* haskid_hh: any own child in the hh; kid2_hh / kid3_hh: 2+ / 3+ given 1+;
   kid3_hh_2: 3+ given 2+. Age 35-44 is the best compromise (most children
   born, few moved out). */

tab kids_hh_cat empgroup if sample_emp == 1 & inrange(age, 35, 44), col
mz_mean haskid_hh n_kid_all kid2_hh kid3_hh kid3_hh_2 if sample_emp == 1 & empgroup <= 3, ///
	by(empgroup) w(w_main) file("$file4") sheet("4a_kidshh_empgroup")
mz_mean haskid_hh n_kid_all kid2_hh kid3_hh kid3_hh_2 if sample_emp == 1 & empgroup <= 3, ///
	by(agegroup empgroup) w(w_main) file("$file4") sheet("4b_kidshh_age_empgroup")
mz_mean haskid_hh n_kid_all kid2_hh kid3_hh kid3_hh_2 if sample_emp == 1 & empgroup <= 3 & inrange(age, 35, 44), ///
	by(empgroup) w(w_main) file("$file4") sheet("4c_kidshh_3544_empgroup")
mz_share kids_hh_cat if sample_emp == 1 & empgroup <= 3 & inrange(age, 35, 44), ///
	by(empgroup) w(w_main) file("$file4") sheet("4d_kidshh_cat_3544")


// *****************************************************************************
// 5) age at birth of the first child (oldest own child in the household)
// *****************************************************************************

tabstat afb_hh if sample_emp == 1 & oldest_u18 == 1, by(empgroup) stat(n mean p50)
mz_mean afb_hh if sample_emp == 1 & empgroup <= 3 & oldest_u18 == 1, ///
	by(empgroup) w(w_main) file("$file4") sheet("5a_afb_empgroup_u18")
mz_mean afb_hh if sample_emp == 1 & empgroup <= 3, ///
	by(empgroup) w(w_main) file("$file4") sheet("5b_afb_empgroup_all")
mz_mean afb_hh if sample_emp == 1 & empgroup <= 3 & oldest_u18 == 1, ///
	by(agegroup empgroup) w(w_main) file("$file4") sheet("5c_afb_age_empgroup_u18")
