********************************************************************************************************************
*** Child Penalties: Childcare expansion and child penalties (event study as in Kleven et al. 2024)
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018 + external regional data 2002-2020
*** Do-file:           07_cc_create_regression_sample.do
*** Created:           01 December 2026
*** Last updated:      10 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Estimates how the expansion of childcare for children under 3 changes the child penalty, following the
***   replication code of Kleven et al. (2024), 420_childcare.do, and the treatment definition of Duletzki.
***   - Treated: West German Kreise (status 2020) whose childcare coverage (under 3) rises by more than
***     $cc_threshold (5 pp) from one year to the next in 2008-2014. Expansion year c* = first such year.
***   - Control: West German Kreise that never have such a jump. Each control Kreis gets a RANDOM placebo
***     expansion year, drawn from the distribution of c* in the treated Kreise (as in Kleven: "random1").
***   - Outcomes as in Kleven (earnings, employment): the existing variables Finc and d_FWorks from 02, unchanged.
***   - Specification as in Kleven (pooled regression, one per outcome and sample):
***       y = treated x e x t (full interaction) + calendar year FE + age FE
***     e = event time relative to the first birth, t = calendar year relative to the expansion (c*).
***     Omitted: e = -1 and t = -1. Coefficients are scaled by the counterfactual outcome without the
***     event-time terms (yhat_c), exactly as in Kleven.
***   The treatment definition follows regional_data/04_check_cc_coverage.R.
***   This file only builds the regression sample (p5 or p4); the regressions are in 07b_cc_regressions_rollout.do
***   and 08_cc_kleven.do.
***
*** STRUCTURE
***   Settings (threshold, seed, sample switches, outcomes)
***   a) Kreis panel: coverage rate, yearly change, treatment dummy, expansion year, random placebo year
***   b) Regression sample: Kreis of the mother in the birth year, treatment, e and t, outcomes
***
*** INPUT DATA
***   p5: $arbeitsdatenpfad/reg_sample_balanced_ags_ext.dta      (from 02b_merge_ext_merkmale.do p5)
***   p4: $arbeitsdatenpfad/reg_sample_balanced_ags_ext_p4.dta   (from 02b_merge_ext_merkmale.do p4)
***
*** OUTPUT DATA
***   $arbeitsdatenpfad/cc_coverage_kreis.dta      (coverage rate per Kreis (status 2020) and year)
***   $arbeitsdatenpfad/cc_treatment_kreis.dta     (treated dummy and (placebo) expansion year per West Kreis)
***   $arbeitsdatenpfad/$cc_regsample.dta  (regression sample, mother x year; cc_regsample.dta (p5) or
***                                         cc_regsample_p4.dta (p4); used in 07b_cc_regressions_rollout.do
***                                         and (p5) in 08_cc_kleven.do)
***   cc_coverage_kreis.dta and cc_treatment_kreis.dta are erased at the end of this file.
***
*** OUTPUT FOR RELEASE
***   YES. $outputpfad_cc/event_years.xlsx (treated / control Kreise per expansion year).
***
*** NOTES
***   - The Kreis panel is built from the mothers in reg_sample_balanced_ags_ext.dta. A Kreis-year
***     only exists if at least one mother of the sample lives there in that year. With the full TPP this should be
***     all Kreis-years; if a year is missing, coverage / change in that Kreis are missing for the next year too.
***   - Treatment is on KREIS level (kreis_2020), not on Gemeinde level: the childcare data (no_cc_03, kids_03)
***     are only available on Kreis level (see 02b). Duletzki also uses Kreise.
***   - The mother's Kreis is the Kreis in the year of the first birth (event_time == 10). For births before
***     2012 this is the first observed AGS (filled backwards in 01). Kleven use the location 3 years after
***     birth; change "event_time == 10" in section b to 13 for that.
***   - $outputpfad_cc and $cc_regsample are defined at the top of this file and are used by
***     07b_cc_regressions_rollout.do, so run both files in this order (as in 00_master.do).
***   - Outcomes are Finc and d_FWorks from 02, unchanged (no zeros filled in, unlike Kleven). Negative Finc
***     (losses) are kept. d_FWorks = 1 also for negative Finc (Kleven: employed = earnings > 0).
***   - Standard errors clustered at the Kreis level (as in the paper draft); Kleven use robust standard
***     errors. Change the global cc_vce to "robust" for Kleven's version.
***   - t is the CALENDAR year relative to the expansion (as in Kleven's code). The equation in
***     paper draft is written with the birth cohort k = by_child1 - c* and one
***     regression per event time. Within one event time e both are the same cells (k = t - e), but the
***     reference group differs (t = -1 vs. k = -1). k is created below (cc_k).
***   - Placebo years are drawn with Stata's random number generator (seed 1234), so they are NOT the same
***     draw as in regional_data/04_check_cc_coverage.R (set.seed(1234) in R). The treated Kreise are identical.
***
*** VARIABLES USED (created in earlier do-files or raw data)
***   Variable               Description                                                                Source
***   kreis_2020             Kreis at territorial status 2020 (5-digit string)                          02b_merge_ext_merkmale
***   Steuerfnr              Tax case ID                                                                01_prepare_tpp_2018_Vollerhebung
***   Jahr                   Tax year                                                                   01_prepare_tpp_2018_Vollerhebung
***   FAlter                 Age woman at end of year                                                   01_prepare_tpp_2018_Vollerhebung
***   Finc                   Wage + entrepreneurial income woman, CPI-adjusted (outcome)                02_sample_restrictions
***   d_FWorks               Woman works (Finc not 0 / missing) (outcome)                               02_sample_restrictions
***   FinData                Woman observed in data this year                                           02_sample_restrictions
***   by_child1              Birth year 1st child                                                       02_sample_restrictions
***   event_time             Years relative to birth of 1st child (+10, birth = 10)                     02_sample_restrictions
***   DSampleAll             Sample: all mothers                                                        02_sample_restrictions
***   DPreLaborInc           Woman: main income wage in pre-birth year                                  02_sample_restrictions
***   DPreEntrInc            Woman: main income entrepreneurial in pre-birth year                       02_sample_restrictions
***   DPreSEInc              Woman: main income self-employment in pre-birth year                       02_sample_restrictions
***   DPreBusiInc            Woman: main income business in pre-birth year                              02_sample_restrictions
***   no_cc_03               Children under 3 in childcare (Kreis)                                      02b_merge_ext_merkmale
***   kids_03                Children under 3 (Kreis)                                                   02b_merge_ext_merkmale
***
*** VARIABLES GENERATED IN THIS FILE
***   Variable               Description
***   kids_03_prev           Children under 3 in the previous year (denominator of the coverage rate)
***   cc_coverage            Childcare coverage under 3 (share 0-1, capped at 1)
***   cc_dcov                Change in coverage to the previous year (share)
***   cc_event               Jump in coverage > $cc_threshold in this year (2008-2014)
***   treated                Kreis is treated (at least one jump), 0 = control (never a jump)
***   cc_year                Expansion year c*: first jump (treated) or random placebo year (control)
***   kreis_birth            Kreis (status 2020) of the mother in the year of the first birth
***   kreis_id               Numeric ID of kreis_birth (for clustering)
***   cc_e                   Event time relative to the first birth (e = -5 ... 10)
***   cc_t                   Calendar year relative to the expansion (t = -5 ... 10)
***   cc_k                   Birth cohort relative to the expansion (k = by_child1 - cc_year)
***   e100, t100             e + 100, t + 100 (factor variables need non-negative values, as in Kleven)
***   In run_cc (not saved): yhat_c, group, e, t, b, se, lb, ub, N_cell, N_obs, n_kreis_treated,
***   n_kreis_control, cov_diff, cov_diff_se, itt, itt_se, tot, tot_se
***   Sheet <outcome>_pen (not saved): penalty_control, penalty_treated, penalty_change (+ _lb, _ub),
***   N_control, N_treated
********************************************************************************************************************


********************************************************************************************************************
*** Settings
********************************************************************************************************************

*** Panel (argument p5 or p4)
***   p5: panel balanced 5 years after birth, output in $outputpfad/balanced_5, sample cc_regsample.dta
***   p4: panel balanced 4 years after birth, output in $outputpfad/balanced_4, sample cc_regsample_p4.dta
*** The globals outputpfad_cc and cc_regsample are used by 07b_cc_regressions_rollout.do (run it right after).
args panel
if "`panel'" == "p5" {
	local infile        "reg_sample_balanced_ags_ext"
	global cc_regsample "cc_regsample"
	global outputpfad_cc "$outputpfad/balanced_5"
}
else if "`panel'" == "p4" {
	local infile        "reg_sample_balanced_ags_ext_p4"
	global cc_regsample "cc_regsample_p4"
	global outputpfad_cc "$outputpfad/balanced_4"
}
else {
	di as error "07_cc_create_regression_sample.do: argument must be p5 or p4"
	exit 198
}
cap mkdir "$outputpfad_cc"		// create the folder if it does not exist yet

*** Threshold for a jump in coverage (share): 0.05 = 5 pp. Robustness: 0.04 and 0.06
global cc_threshold 0.05

*** Years in which a jump counts as an expansion (as in regional_data/04_check_cc_coverage.R)
global cc_first 2008
global cc_last  2014

*** Standard errors: clustered at the Kreis (paper draft). Kleven: "robust"
global cc_vce "cluster kreis_id"

*** choose the samples here - just write the names of the sample dummies
*** Samples are defined by the main income source of the mother in the pre-birth year (t-1), from 02:
***   DSampleAll     all mothers
***   DPreLaborInc   main income in t-1: wage (EMPL)
***   DPreEntrInc    main income in t-1: entrepreneurial (SE + business + agriculture)
***   DPreSEInc      main income in t-1: self-employment only (freelance)
***   DPreBusiInc    main income in t-1: business income only
global cc_samples DSampleAll DPreLaborInc DPreEntrInc

*** Outcomes: existing variables from 02, used unchanged (Kleven: earnings and employment)
*** Finc     = wage + entrepreneurial income woman, CPI-adjusted
*** d_FWorks = woman works (Finc not 0 and not missing; missing if not observed)
global cc_outcomes Finc d_FWorks

*** years after the expansion used for the child penalties per year after birth
*** (sheet <outcome>_pen): average over t = cc_tpost_min to cc_tpost_max
global cc_tpost_min 0
global cc_tpost_max 5

*** Kreis-level controls (empty = Kleven's specification: only age and year FE); For a categorical control such as urban, write i.urban in the global.
*** Also note that missing controls cause an observation to be dropped so check how sample changes, how well populated my controls are etc
global cc_controls gew_ab_03 gew_ab_04 debt einnahmen ausgaben ausg_pers bip_pc heb_grst_a heb_grst_b heb_gewst flaeche_01 kids_03 kids_36 kids_610 bev_w1865 sh_fem_2040 bev_w65p bev_w2040 pop births in_gem_1850 out_gem_1850 in_kr_1850 out_kr_1850 sh_fem_ptime sh_fem_acad sh_foreign unemployed svb_w no_cc_03 no_cc_03_gt no_cc_36 cc_rate_03 cc_rate_36 urban etw_01 etw_02 etw_03 etw_04 etw_05 etw_06 etw_07 etw_08 arbn_01 arbn_02 arbn_03 arbn_04 arbn_05 arbn_06 arbn_07 arbn_08 selbst_01 selbst_02 selbst_03 selbst_04 selbst_05 selbst_06 selbst_07 selbst_08 turnout sh_cdu empl_paed tagespfl nl_01 nl_16 gew_an_01 gew_an_02 gew_an_03 gew_an_04 gew_ab_01 gew_ab_02

********************************************************************************************************************
*** a. Kreis panel: coverage, treatment and (placebo) expansion year
********************************************************************************************************************

*** start from the data set of 02b (no csv import any more)
*** (1) Load the regression sample with the external characteristics (only the variables needed here)
use kreis_2020 Jahr no_cc_03 kids_03 using "$arbeitsdatenpfad/`infile'.dta", clear

*** (2) Childcare variables on Kreis (status 2020) x year level
* They are Kreis-level variables, identical for all mothers in one Kreis and year (merged in 02b)
drop if kreis_2020 == ""				// mothers without AGS (no Kreis)
collapse (firstnm) no_cc_03 kids_03, by(kreis_2020 Jahr)
isid kreis_2020 Jahr					// check: one row per Kreis and year

*** (3) Coverage rate: children in care / children under 3 on 31.12. of the PREVIOUS year
* (official definition of the Betreuungsquote, as in regional_data/04_check_cc_coverage.R)
* xtset + L. gives a missing value if the previous year is missing (no shift across gaps)
egen kreis_id = group(kreis_2020)
xtset kreis_id Jahr
gen kids_03_prev = L.kids_03
gen cc_coverage  = no_cc_03 / kids_03_prev
replace cc_coverage = 1 if cc_coverage > 1 & cc_coverage != .	// cap at 100%
sum cc_coverage

*** (4) Yearly change (absolute, in shares) and expansion events
gen cc_dcov  = cc_coverage - L.cc_coverage
gen cc_event = (cc_dcov > $cc_threshold & cc_dcov != . & inrange(Jahr, $cc_first, $cc_last))

*** Save the coverage per Kreis and year (key renamed for the merge with the mothers in section b)
preserve
	keep kreis_2020 Jahr cc_coverage cc_dcov
	rename kreis_2020 kreis_birth
	label variable kreis_birth	"Kreisschlüssel Gebietsstand 2020"
	label variable cc_coverage	"Betreuungsquote unter 3 Jahren (Anteil, Vorjahreskinder)"
	label variable cc_dcov		"Änderung der Betreuungsquote zum Vorjahr"
	save "$arbeitsdatenpfad/cc_coverage_kreis.dta", replace
restore

*** (5) Treatment: West German Kreise only (Kreis code 01-10; Berlin = 11 counts as East, as in R)
keep if real(substr(kreis_2020, 1, 2)) <= 10

* Only Kreise with at least one year where we observe coverage data in 2008-2014 
bysort kreis_2020: egen temp_n = total(cc_dcov != . & inrange(Jahr, $cc_first, $cc_last))
keep if temp_n > 0

* Expansion year c* = first year with a jump; treated = Kreis has at least one jump
gen temp_year = Jahr if cc_event == 1
bysort kreis_2020: egen cc_year = min(temp_year)
gen treated = (cc_year != .)

* One row per Kreis
keep kreis_2020 treated cc_year
duplicates drop
isid kreis_2020

*** (6) Random placebo year for the control Kreise
* Drawn with replacement from the expansion years of the treated Kreise (as Kleven / the R file)
sort kreis_2020							// fixed order, so the draw is the same in every run
preserve
	keep if treated == 1
	keep cc_year
	gen draw = _n						// number of the treated Kreis
	rename cc_year placebo_year
	tempfile treat_years
	save `treat_years'
	local n_treat = _N
restore

set seed 1202
gen draw = runiformint(1, `n_treat') if treated == 0
merge m:1 draw using `treat_years', keep(master match) nogen
replace cc_year = placebo_year if treated == 0
drop draw placebo_year

*** Counts for the log (not for release)
tab cc_year treated, m

*** Save
rename kreis_2020 kreis_birth			// merge key for the mothers (section b)
label variable kreis_birth	"Kreisschlüssel Gebietsstand 2020"
label variable treated		"Kreis mit Kita-Ausbau > Schwelle in einem Jahr (1=ja)"
label variable cc_year		"Ausbaujahr (treated) bzw. zufälliges Placebo-Jahr (control)"
sort kreis_birth
save "$arbeitsdatenpfad/cc_treatment_kreis.dta", replace


bys cc_year treated: egen count = sum(treated)

// number of treated / control Kreise per expansion year (cc_year = year a Kreis becomes treated)

keep cc_year treated count 
duplicates drop
sort treated cc_year
export excel using "$outputpfad_cc/event_years", firstrow(variables) sheet("events", replace)




********************************************************************************************************************
*** b. Regression sample
********************************************************************************************************************

use "$arbeitsdatenpfad/`infile'.dta", clear

*** Kreis of the mother in the year of the first birth (event_time == 10)
* Empty strings are sorted first, so the last observation holds the Kreis of the birth year
cap drop temp
gen temp = kreis_2020 if event_time == 10
bysort Steuerfnr (temp): gen kreis_birth = temp[_N]
drop temp

*count if by_child1 == Jahr & DPreEntrInc == 1 & FinData == 1 & kreis_birth != ""

*** Treatment and expansion year; keeps only mothers in West German treated / control Kreise
merge m:1 kreis_birth using "$arbeitsdatenpfad/cc_treatment_kreis.dta", keep(match) nogen

*** Coverage of the birth Kreis in each year (used for the first stage / TOT)
merge m:1 kreis_birth Jahr using "$arbeitsdatenpfad/cc_coverage_kreis.dta", keep(master match) nogen

*** Event times
gen cc_e = event_time - 10				// relative to the first birth (birth = 0)
gen cc_t = Jahr - cc_year				// calendar year relative to the expansion (as in Kleven)
gen cc_k = by_child1 - cc_year			// birth cohort relative to the expansion

* Window as in Kleven: e and t from -5 to 10
keep if inrange(cc_e, -5, 10) & inrange(cc_t, -5, 10)

* +100 so that factor variables have no negative values (as in Kleven); e = -1 and t = -1 are 99
gen e100 = cc_e + 100
gen t100 = cc_t + 100

*** Numeric Kreis ID for clustering
egen kreis_id = group(kreis_birth)

*** Labels
label variable kreis_birth	"Kreis (Gebietsstand 2020) im Geburtsjahr des 1. Kindes"
label variable kreis_id		"Kreis-ID (numerisch, für Cluster)"
label variable cc_e			"Jahre relativ zur Geburt des 1. Kindes"
label variable cc_t			"Kalenderjahr relativ zum Kita-Ausbau"
label variable cc_k			"Geburtskohorte relativ zum Kita-Ausbau"
label variable e100			"cc_e + 100"
label variable t100			"cc_t + 100"


* gen dummy for having any entrepreneurial income
gen d_Fanyentr = (Finc_entr_adj != 0 & Finc_entr_adj != .)
gen d_Fanyposentr = (Finc_entr_adj != 0 & Finc_entr_adj != . & Finc_entr_adj > 0)

*** Keep only the variables needed (smaller data set)
keep Steuerfnr Jahr FAlter FinData by_child1 kreis_birth kreis_id treated cc_year cc_coverage ///
	cc_e cc_t cc_k e100 t100 Finc d_FWorks $cc_controls Fmainincome d_Fmainentr d_Fanyentr d_Fanyposentr ///
	DSampleAll DPreLaborInc DPreEntrInc DPreSEInc DPreBusiInc	// all sample dummies, so any sample can be chosen

*** Counts for the log (not for release)
tab cc_t treated
tab cc_e treated

compress
save "$arbeitsdatenpfad/$cc_regsample.dta", replace

cap erase "$arbeitsdatenpfad/cc_treatment_kreis.dta"
cap erase "$arbeitsdatenpfad/cc_coverage_kreis.dta"

exit