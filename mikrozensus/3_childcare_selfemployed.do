********************************************************************************
*** Mikrozensus 2018: childcare and the self-employed
********************************************************************************
*** Data:          Mikrozensus 2018, Remote SUF
*** Do-file:       3_childcare_selfemployed.do (called by 0_master.do)
*** Created:       11 December 2026
*** Last updated:  11 December 2026
*** Author:        Amelie Grosenick
***
*** PURPOSE
***   Childcare use and views on reconciling work and childcare of the
***   self-employed (age 18-64), always by gender (male, female, both),
***   unweighted and weighted, and split by
***     - gender only
***     - with / without employees
***     - income quintile (among the self-employed)
***     - comparison: self-employed vs. employees
***
*** STRUCTURE
***   1) Ad hoc module 2018 (EF28xx, weight EF956), one sheet per variable
***   2) Part-time because of childcare (EF130 / EF179U1, weight EF952)
***   3) Day care use of own children (children's records, weight EF952)
***
*** INPUT DATA:    $data_clean/mz2018_prep.dta (from 1_prep.do)
*** OUTPUT DATA:   none
***
*** OUTPUT FOR RELEASE (one sheet per variable / table, see sheet "readme")
***   $exp/mz_3a_childcare_gender.xlsx       by gender
***   $exp/mz_3b_childcare_employees.xlsx    by gender x with / without employees
***   $exp/mz_3c_childcare_incq5.xlsx        by gender x income quintile
***   $exp/mz_3d_childcare_se_vs_emp.xlsx    by gender x employment group
***   $exp/mz_3e_childcare_parttime_kita.xlsx  sections 2) and 3)
***   The ad hoc module is a small subsample: check cells with small N.
********************************************************************************

* Load data
use "$data_clean/mz2018_prep.dta", clear

* output files (deleted first so that no old sheets remain)
global file3a "$exp/mz_3a_childcare_gender.xlsx"
global file3b "$exp/mz_3b_childcare_employees.xlsx"
global file3c "$exp/mz_3c_childcare_incq5.xlsx"
global file3d "$exp/mz_3d_childcare_se_vs_emp.xlsx"
global file3e "$exp/mz_3e_childcare_parttime_kita.xlsx"

foreach f in "$file3a" "$file3b" "$file3c" "$file3d" "$file3e" {
	capture erase "`f'"
	mz_readme, file("`f'")
}


// *****************************************************************************
// 1) ad hoc module 2018: work and family
// *****************************************************************************

/* EF2800 own children < 15 in hh             EF2808 days off for care: possible
   EF2801 care for own children in other hh    EF2809 main obstacle to reconcile work and care
   EF2802 use of childcare services            EF2810 not employed because of care
   EF2803 reason for not using childcare       EF2811 interruption >= 1 month for childcare
   EF2805 care for relatives 15+               EF2812 parental leave
   EF2806 effect of care on employment         EF2813 duration of the interruption
   EF2807 flexible working time for care       EF2814-EF2816 care for sick / disabled / older relatives
   The questions are filtered (e.g. EF2803 only for parents not using childcare);
   persons not asked have negative codes and are dropped in the tables. */

// sample sizes in the ad hoc subsample

tab adhoc sample_se, m
tab gender selfemp_emp if sample_se == 1 & adhoc == 1, m
tab gender inc_q5 if sample_se == 1 & adhoc == 1, m
tab parent gender if sample_se == 1 & adhoc == 1, m

// tables for each ad hoc variable in the data

local adhocvars EF2800 EF2801 EF2802 EF2803 EF2805 EF2806 EF2807 EF2808 EF2809 EF2810 ///
	EF2811 EF2812 EF2813 EF2814 EF2815 EF2816

foreach v of local adhocvars {
	capture confirm variable `v'
	if _rc != 0 continue

	* codes and labels, all self-employed in the subsample
	tab `v' gender if sample_se == 1 & adhoc == 1, m

	* self-employed by gender
	mz_share `v' if sample_se == 1 & adhoc == 1, w(w_adhoc) file("$file3a") sheet("`v'")

	* self-employed by gender and with / without employees
	mz_share `v' if sample_se == 1 & adhoc == 1, by(selfemp_emp) w(w_adhoc) file("$file3b") sheet("`v'")

	* self-employed by gender and income quintile
	mz_share `v' if sample_se == 1 & adhoc == 1, by(inc_q5) w(w_adhoc) file("$file3c") sheet("`v'")

	* comparison self-employed (without / with employees) and employees
	mz_share `v' if sample_emp == 1 & adhoc == 1 & empgroup <= 3, by(empgroup) w(w_adhoc) file("$file3d") sheet("`v'")
}


// *****************************************************************************
// 2) part-time because of childcare (full sample)
// *****************************************************************************

// part-time self-employed: main reason is childcare (EF130 = 7)

tab pt_childcare gender if sample_se == 1 & parttime == 1, col
mz_mean pt_childcare if sample_se == 1 & parttime == 1, w(w_main) file("$file3e") sheet("2a_ptchild_gender")
mz_mean pt_childcare if sample_se == 1 & parttime == 1, by(selfemp_emp) w(w_main) file("$file3e") sheet("2b_ptchild_emp")
mz_mean pt_childcare if sample_se == 1 & parttime == 1, by(inc_q5) w(w_main) file("$file3e") sheet("2c_ptchild_incq5")
mz_mean pt_childcare if sample_emp == 1 & parttime == 1 & empgroup <= 3, by(empgroup) w(w_main) file("$file3e") sheet("2d_ptchild_empgroup")

// same for parents of children < 15 only

mz_mean pt_childcare if sample_se == 1 & parttime == 1 & parent == 1, by(selfemp_emp) w(w_main) file("$file3e") sheet("2e_ptchild_emp_parents")
mz_mean pt_childcare if sample_emp == 1 & parttime == 1 & parent == 1 & empgroup <= 3, by(empgroup) w(w_main) file("$file3e") sheet("2f_ptchild_empgr_parents")

// part-time because no childcare available / affordable (EF179U1)

capture confirm variable EF179U1
if _rc == 0 {
	tab EF179U1 gender if sample_se == 1, m
	mz_share EF179U1 if sample_se == 1, by(selfemp_emp) w(w_main) file("$file3e") sheet("2g_EF179U1_emp")
	mz_share EF179U1 if sample_se == 1, by(inc_q5) w(w_main) file("$file3e") sheet("2h_EF179U1_incq5")
	mz_share EF179U1 if sample_emp == 1 & empgroup <= 3, by(empgroup) w(w_main) file("$file3e") sheet("2i_EF179U1_empgroup")
}


// *****************************************************************************
// 3) day care use of own children (parents with day care information)
// *****************************************************************************

// at least one own child / share of own children in day care in the last 4 weeks

tab kita_any gender if sample_se == 1, col
mz_mean kita_any kita_share if sample_se == 1, w(w_main) file("$file3e") sheet("3a_kita_gender")
mz_mean kita_any kita_share if sample_se == 1, by(selfemp_emp) w(w_main) file("$file3e") sheet("3b_kita_emp")
mz_mean kita_any kita_share if sample_se == 1, by(inc_q5) w(w_main) file("$file3e") sheet("3c_kita_incq5")
mz_mean kita_any kita_share if sample_se == 1, by(kidgroup) w(w_main) file("$file3e") sheet("3d_kita_kidgroup")
mz_mean kita_any kita_share if sample_emp == 1 & empgroup <= 3, by(empgroup) w(w_main) file("$file3e") sheet("3e_kita_empgroup")

// youngest child 0-2 / 3-5 only: self-employed vs. employees

mz_mean kita_any if sample_emp == 1 & empgroup <= 3 & kidgroup == 1, by(empgroup) w(w_main) file("$file3e") sheet("3f_kita_empgr_young02")
mz_mean kita_any if sample_emp == 1 & empgroup <= 3 & kidgroup == 2, by(empgroup) w(w_main) file("$file3e") sheet("3g_kita_empgr_young35")
