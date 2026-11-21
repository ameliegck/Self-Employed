********************************************************************************
*** Mikrozensus 2018: descriptive statistics of the self-employed
********************************************************************************
*** Data:          Mikrozensus 2018, Remote SUF
*** Do-file:       2_descriptives_selfemployed.do (called by 0_master.do)
*** Created:       11 December 2026
*** Last updated:  11 December 2026
*** Author:        Amelie Grosenick
***
*** PURPOSE
***   Descriptive statistics of the self-employed (age 18-64, employed), always
***   by gender (male, female, both), unweighted and weighted (EF952).
***
*** STRUCTURE
***   1) Self-employment among all employed
***   2) Self-employed with / without employees, firm size
***   3) Demographics and children
***   4) Working time
***   5) Income
***   6) Sectors: counts, mean income, with / without employees, gender gap
***   7) Raw gender gaps (income, hours, income per hour): all SE, solo SE, SE with employees
***
*** INPUT DATA:    $data_clean/mz2018_prep.dta (from 1_prep.do)
*** OUTPUT DATA:   none
***
*** OUTPUT FOR RELEASE
***   $exp/mz_2_descriptives_selfemployed.xlsx, one sheet per table
***   (columns explained in sheet "readme"). Check cells with small N.
********************************************************************************

* Load data
use "$data_clean/mz2018_prep.dta", clear

* output file (deleted first so that no old sheets remain)
global file2 "$exp/mz_2_descriptives_selfemployed.xlsx"
capture erase "$file2"
mz_readme, file("$file2")

* sample sizes
tab sample_emp gender, m
tab sample_se gender, m
tab sample_se gender [iw = w_main]


// *****************************************************************************
// 1) self-employment among all employed (age 18-64)
// *****************************************************************************

// Stellung im Beruf, detailed

tab stib gender if sample_emp == 1, col
mz_share stib if sample_emp == 1, w(w_main) file("$file2") sheet("1a_stib_employed")

// employment groups

tab empgroup gender if sample_emp == 1, col
tab empgroup gender if sample_emp == 1 [iw = w_main], col
mz_share empgroup if sample_emp == 1, w(w_main) file("$file2") sheet("1b_empgroup_employed")

// share self-employed among employed, by age group and by children

mz_mean selfemp if sample_emp == 1, w(w_main) file("$file2") sheet("1c_sh_selfemp")
mz_mean selfemp if sample_emp == 1, by(agegroup) w(w_main) file("$file2") sheet("1d_sh_selfemp_age")
mz_mean selfemp if sample_emp == 1, by(kidgroup) w(w_main) file("$file2") sheet("1e_sh_selfemp_kids")
mz_mean selfemp if sample_emp == 1, by(east) w(w_main) file("$file2") sheet("1f_sh_selfemp_east")

// share of women: among all self-employed and by employment group (row gender = both)

mz_mean female if sample_se == 1, nosplit w(w_main) file("$file2") sheet("1g_sh_women_se")
mz_mean female if sample_emp == 1, by(empgroup) nosplit w(w_main) file("$file2") sheet("1h_sh_women_empgroup")


// *****************************************************************************
// 2) self-employed with / without employees, firm size
// *****************************************************************************

tab selfemp_emp gender if sample_se == 1, col
tab selfemp_emp gender if sample_se == 1 [iw = w_main], col
mz_share selfemp_emp if sample_se == 1, w(w_main) file("$file2") sheet("2a_se_employees")

tab firmsize gender if sample_se == 1, col
mz_share firmsize if sample_se == 1, w(w_main) file("$file2") sheet("2b_se_firmsize")
mz_share firmsize if sample_se == 1, by(selfemp_emp) w(w_main) file("$file2") sheet("2c_se_firmsize_emp")

// freelancers (Freiberufler, EF542a)

mz_share freib if sample_se == 1, by(selfemp_emp) w(w_main) file("$file2") sheet("2d_se_freiberufler")


// *****************************************************************************
// 3) demographics and children
// *****************************************************************************

// means: self-employed (by employees) compared to employees

mz_mean age couple east parent n_kid_u15 n_kid_u6 n_kid_u3 if sample_emp == 1 & empgroup <= 3, ///
	by(empgroup) w(w_main) file("$file2") sheet("3a_demo_means_empgroup")

// distributions among the self-employed

tab agegroup gender if sample_se == 1, col
mz_share agegroup if sample_se == 1, w(w_main) file("$file2") sheet("3b_se_agegroup")

tab civilstatus gender if sample_se == 1, col
mz_share civilstatus if sample_se == 1, w(w_main) file("$file2") sheet("3c_se_civilstatus")

tab kidgroup gender if sample_se == 1, col
mz_share kidgroup if sample_se == 1, w(w_main) file("$file2") sheet("3d_se_kidgroup")
mz_share kidgroup if sample_se == 1, by(selfemp_emp) w(w_main) file("$file2") sheet("3e_se_kidgroup_emp")

tab n_kid_u15 gender if sample_se == 1, col
mz_share n_kid_u15 if sample_se == 1, w(w_main) file("$file2") sheet("3f_se_nkids")


// *****************************************************************************
// 4) working time
// *****************************************************************************

// hours and part-time: self-employed (by employees) compared to employees

tabstat hours if sample_emp == 1 & empgroup <= 3, by(empgroup) stat(n mean p50)
mz_mean hours parttime if sample_emp == 1 & empgroup <= 3, by(empgroup) w(w_main) file("$file2") sheet("4a_hours_empgroup")

// hours by age of the youngest child (self-employed)

mz_mean hours parttime if sample_se == 1, by(kidgroup) w(w_main) file("$file2") sheet("4b_se_hours_kids")

// distribution of weekly hours: solo SE, SE with employees, employees

mz_share hoursgroup if sample_emp == 1 & empgroup <= 3, by(empgroup) w(w_main) file("$file2") sheet("4d_hoursgroup_empgroup")

// reasons for part-time work (part-time self-employed)

tab ptreason gender if sample_se == 1 & parttime == 1, col
mz_share ptreason if sample_se == 1 & parttime == 1, w(w_main) file("$file2") sheet("4c_se_ptreason")


// *****************************************************************************
// 5) income
// *****************************************************************************

// mean personal net income: self-employed (by employees) compared to employees

tabstat inc_net if sample_emp == 1 & empgroup <= 3, by(empgroup) stat(n mean p50)
mz_mean inc_net if sample_emp == 1 & empgroup <= 3, by(empgroup) w(w_main) file("$file2") sheet("5a_inc_empgroup")

// income brackets (self-employed)

tab inc_bracket gender if sample_se == 1, col
mz_share inc_bracket if sample_se == 1, w(w_main) file("$file2") sheet("5b_se_incbracket")

// income quintiles (pooled over gender): distribution and bounds

tab inc_q5 gender if sample_se == 1, col
mz_share inc_q5 if sample_se == 1, w(w_main) file("$file2") sheet("5c_se_incq5")
mz_mean inc_net if sample_se == 1, by(inc_q5) w(w_main) file("$file2") sheet("5d_se_inc_by_q5")

// income by employees and by children

mz_mean inc_net if sample_se == 1, by(selfemp_emp) w(w_main) file("$file2") sheet("5e_se_inc_emp")
mz_mean inc_net if sample_se == 1, by(kidgroup) w(w_main) file("$file2") sheet("5f_se_inc_kids")

// income distribution of men and women: solo SE and SE with employees

mz_share inc_bracket if sample_se == 1, by(selfemp_emp) w(w_main) file("$file2") sheet("5g_se_incbracket_emp")
mz_share inc_q5 if sample_se == 1, by(selfemp_emp) w(w_main) file("$file2") sheet("5h_se_incq5_emp")

// share of women in each income bracket / quintile (row gender = both)

mz_mean female if sample_se == 1, by(inc_bracket) nosplit w(w_main) file("$file2") sheet("5i_sh_women_incbracket")
mz_mean female if sample_se == 1, by(selfemp_emp inc_q5) nosplit w(w_main) file("$file2") sheet("5j_sh_women_emp_incq5")

// income by start of the current SE relative to the birth of the first child

tab se_timing gender if sample_se == 1, col
mz_mean inc_net if sample_se == 1, by(se_timing) w(w_main) file("$file2") sheet("5k_se_inc_timing")
mz_mean inc_net if sample_se == 1, by(selfemp_emp se_timing) w(w_main) file("$file2") sheet("5l_se_inc_emp_timing")


// *****************************************************************************
// 6) sectors
// *****************************************************************************

// original coding of the sector (EF137), to check the grouping in 1_prep.do

tab wz gender if sample_se == 1, m
mz_share wz if sample_se == 1, w(w_main) file("$file2") sheet("6a_se_sector_original")

// sector sections: counts and shares

tab sector gender if sample_se == 1, col
tab sector gender if sample_se == 1 [iw = w_main], col
mz_share sector if sample_se == 1, w(w_main) file("$file2") sheet("6b_se_sector")

// mean income by sector

tabstat inc_net if sample_se == 1, by(sector) stat(n mean p50)
mz_mean inc_net if sample_se == 1, by(sector) w(w_main) file("$file2") sheet("6c_se_sector_inc")

// sector by with / without employees

mz_share sector if sample_se == 1, by(selfemp_emp) w(w_main) file("$file2") sheet("6d_se_sector_emp")

// share self-employed within each sector (all employed)

mz_mean selfemp if sample_emp == 1, by(sector) w(w_main) file("$file2") sheet("6e_sh_selfemp_sector")

// sector of self-employed parents (own child < 15)

mz_share sector if sample_se == 1, by(parent) w(w_main) file("$file2") sheet("6f_se_sector_parent")

// mean income by sector: solo SE and SE with employees

mz_mean inc_net if sample_se == 1, by(selfemp_emp sector) w(w_main) file("$file2") sheet("6g_se_sector_inc_emp")

// raw gender income gap by sector

mz_gap inc_net if sample_se == 1, by(sector) w(w_main) file("$file2") sheet("6h_se_sector_incgap")


// *****************************************************************************
// 7) raw gender gaps (men minus women)
// *****************************************************************************

// income: all self-employed, solo / with employees, compared to employees

mz_gap inc_net if sample_se == 1, w(w_main) file("$file2") sheet("7a_incgap_se")
mz_gap inc_net if sample_se == 1, by(selfemp_emp) w(w_main) file("$file2") sheet("7b_incgap_se_emp")
mz_gap inc_net if sample_emp == 1 & empgroup <= 3, by(empgroup) w(w_main) file("$file2") sheet("7c_incgap_empgroup")

// income gap by age of the youngest child and by age group (self-employed)

mz_gap inc_net if sample_se == 1, by(kidgroup) w(w_main) file("$file2") sheet("7d_incgap_se_kids")
mz_gap inc_net if sample_se == 1, by(agegroup) w(w_main) file("$file2") sheet("7e_incgap_se_age")

// hours gap

mz_gap hours if sample_se == 1, by(selfemp_emp) w(w_main) file("$file2") sheet("7f_hoursgap_se_emp")
mz_gap hours if sample_emp == 1 & empgroup <= 3, by(empgroup) w(w_main) file("$file2") sheet("7g_hoursgap_empgroup")
mz_gap hours if sample_se == 1, w(w_main) file("$file2") sheet("7h_hoursgap_se")

// gap in net income per hour (income gap net of hours differences)

mz_gap inc_hour if sample_se == 1, w(w_main) file("$file2") sheet("7i_hourincgap_se")
mz_gap inc_hour if sample_emp == 1 & empgroup <= 3, by(empgroup) w(w_main) file("$file2") sheet("7j_hourincgap_empgroup")
mz_gap inc_hour if sample_se == 1, by(kidgroup) w(w_main) file("$file2") sheet("7k_hourincgap_se_kids")
