********************************************************************************************************************
*** Child Penalties: Child penalty event studies, same main income source in both years before birth
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           03b_child_penalties_twoyearsbefore.do
*** Created:           27 October 2026
*** Last updated:      07 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Same event studies as in 03_child_penalties.do (balanced sample, women and men, outcome total income
***   Finc / Minc), but for stricter samples: the main income source is the same in BOTH years before the first
***   birth (t-2 and t-1): entrepreneurial income (DPreEntrInc2) or wage income (DPreLaborInc2).
***   The new sample dummies are added to reg_sample_balanced.dta (data set is overwritten).
***   Needs reg_sample_balanced.dta from 02c_regsample_variables.do. Uses the user-written command ereplace.
***
*** STRUCTURE
***   0) Sample dummies main income entrepreneurial / labor in t-2 and t-1 (women and men), save data set;
***      outcomes per sample (globals out_<sample>), samples to run
***   1) Program run_es: one regression and Excel export
***   2) Balanced sample
***
*** INPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced.dta (from 02c_regsample_variables.do)
***
*** OUTPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced.dta (OVERWRITTEN: input + DPreEntrInc2(_M), DPreLaborInc2(_M))
***
*** OUTPUT FOR RELEASE
***   YES. Regression results (coefficients, 95% CI, relative gap, N) as Excel files in $outputpfad, one sheet
***   per outcome (sheets Finc and Minc).
***   $outputpfad/rel_gap_DPreLaborInc2 (sheets: Finc, Minc)
***   $outputpfad/rel_gap_DPreEntrInc2  (sheets: Finc, Minc)
***
*** VARIABLES USED (created in earlier do-files or raw data)
***   Variable               Description                                                                Source
***   Steuerfnr              Household ID (tax case)                                                    01_prepare_tpp_2018_Vollerhebung
***   Jahr                   Tax year                                                                   01_prepare_tpp_2018_Vollerhebung
***   by_child1              Birth year of the 1st child                                                02_sample_restrictions
***   event_time             Years relative to birth of 1st child (+10, birth = 10)                     02_sample_restrictions
***   FAlter, MAlter         Age woman / man at end of year                                             01_prepare_tpp_2018_Vollerhebung
***   FinData, MinData       Woman / man observed in data this year                                     02_sample_restrictions
***   Finc, Minc             Wage + entrepreneurial income woman / man, CPI-adjusted (outcome)          02_sample_restrictions
***   Fmainincome            Main income woman (1 wage, 2 entrepr., 3 capital, 4 none)                  02_sample_restrictions
***   Mmainincome            Main income man (1 wage, 2 entrepr., 3 capital, 4 none)                    02_sample_restrictions
***
*** VARIABLES GENERATED IN THIS FILE
***   Variable               Description
***   DPreEntrInc2           Woman: main income entrepreneurial in t-2 AND t-1 (saved)
***   DPreEntrInc2_M         Man: main income entrepreneurial in t-2 AND t-1 (saved)
***   DPreLaborInc2          Woman: main income wage in t-2 AND t-1 (saved)
***   DPreLaborInc2_M        Man: main income wage in t-2 AND t-1 (saved)
***   In run_es (not saved): VAR_p, estimate, min95, max95, VAR_c, _cmin95, _cmax95, gap, gap_lb, gap_ub, N
********************************************************************************************************************

********************************************************************************************************************
*** 0. Outcomes per sample
********************************************************************************************************************

*** SELFEMPL ALREADY both years before birth (same for employed)
use "$arbeitsdatenpfad/reg_sample_balanced.dta", clear

*** drop the dummies if they already exist (e.g. from an earlier run of this file, which
*** saves them in reg_sample_balanced.dta); otherwise "gen" stops with "variable already defined"
cap drop DPreEntrInc2 DPreEntrInc2_M DPreLaborInc2 DPreLaborInc2_M


// Main income entrepreneurial in t-2 and t-1
gen DPreEntrInc2 = 0
replace DPreEntrInc2 = 1 if Fmainincome == 2
replace DPreEntrInc2 = 0 if Jahr < (by_child1 - 2)
replace DPreEntrInc2 = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreEntrInc2 = sum(DPreEntrInc2)
bys Steuerfnr: ereplace DPreEntrInc2 = max(DPreEntrInc2)
replace DPreEntrInc2 = 0 if DPreEntrInc2 < 2
replace DPreEntrInc2 = 1 if DPreEntrInc2 == 2

gen DPreEntrInc2_M = 0
replace DPreEntrInc2_M = 1 if Mmainincome == 2
replace DPreEntrInc2_M = 0 if Jahr < (by_child1 - 2)
replace DPreEntrInc2_M = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreEntrInc2_M = sum(DPreEntrInc2_M)
bys Steuerfnr: ereplace DPreEntrInc2_M = max(DPreEntrInc2_M)
replace DPreEntrInc2_M = 0 if DPreEntrInc2_M < 2
replace DPreEntrInc2_M = 1 if DPreEntrInc2_M == 2


// Main income labor in t-2 and t-1
gen DPreLaborInc2 = 0
replace DPreLaborInc2 = 1 if Fmainincome == 1
replace DPreLaborInc2 = 0 if Jahr < (by_child1 - 2)
replace DPreLaborInc2 = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreLaborInc2 = sum(DPreLaborInc2)
bys Steuerfnr: ereplace DPreLaborInc2 = max(DPreLaborInc2)
replace DPreLaborInc2 = 0 if DPreLaborInc2 < 2
replace DPreLaborInc2 = 1 if DPreLaborInc2 == 2

gen DPreLaborInc2_M = 0
replace DPreLaborInc2_M = 1 if Mmainincome == 1
replace DPreLaborInc2_M = 0 if Jahr < (by_child1 - 2)
replace DPreLaborInc2_M = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreLaborInc2_M = sum(DPreLaborInc2_M)
bys Steuerfnr: ereplace DPreLaborInc2_M = max(DPreLaborInc2_M)
replace DPreLaborInc2_M = 0 if DPreLaborInc2_M < 2
replace DPreLaborInc2_M = 1 if DPreLaborInc2_M == 2


save "$arbeitsdatenpfad/reg_sample_balanced.dta", replace


*** Income types (without the prefix F or M). The prefix Finc_ / Minc_ is added below.
*** DSampleAll:   all mothers / fathers                        -> all income types
*** DPreLaborInc: main income in pre-birth year is labor income -> only wage income
*** DPreEntrInc:  main income in pre-birth year is entrepr. inc. -> only self-employment, business, total entrepr.
global out_DPreLaborInc2 inc
global out_DPreEntrInc2  inc

*** Samples to run
global samples_sel DPreLaborInc2 DPreEntrInc2


********************************************************************************************************************
*** 1. Program: one event-study regression and Excel export
********************************************************************************************************************
/*
	Same estimation as in 03_child_penalties.do (sections D-F):
	- load the balanced sample, keep the subsample, regress the outcome on event-time dummies
	  (pre-birth year omitted), controlling for age and calendar year
	- coefficients and 95% CI per event time, counterfactual, relative gap
	- export to Excel, one sheet per outcome

	Arguments:
	  var      outcome variable (e.g. Finc_labor_adj)
	  sample   sample-split variable (women: e.g. DPreLaborInc, men: e.g. DPreLaborInc_M)
	  sex      F = woman (controls for FAlter, keeps FinData == 1), M = man (MAlter, MinData == 1)
	  file     name of the Excel file in $outputpfad
	  restrict optional: additional sample restriction (e.g. DMarried_pre2), keep if == 1
*/

capture program drop run_es
program define run_es
	args var sample sex file restrict

	use "$arbeitsdatenpfad/reg_sample_balanced.dta", clear

	*** Optional restriction (married / single in t-2)
	if "`restrict'" != "" {
		keep if `restrict' == 1
	}

	*** Keep observed person and choose the age control
	if "`sex'" == "F" {
		keep if FinData == 1 // drop those with missing female observations
		local age FAlter
	}
	else {
		keep if MinData == 1 // drop those with missing male observations
		local age MAlter
	}

	*** Sample split
	keep if `sample' == 1

	*** Skip if there are no observations (otherwise reg stops the do-file)
	qui count
	if r(N) == 0 {
		di "No observations for `var' in sample `sample' `restrict': skipped"
		exit
	}

	*** Event-time regression
	reg `var' ib9.event_time* i.`age' i.Jahr, r
	predict `var'_p, xb // linear prediction

	*** Save regression coefficients as variables
	gen estimate = .
	gen min95 = .
	gen max95 = .
	gen N = e(N) // number of observations per regression

	replace estimate = 0 if event_time == 9
	replace min95 = 0 if event_time == 9
	replace max95 = 0 if event_time == 9

	foreach i of numlist 8(1)15 {
		if `i' ~= 9 {
			replace estimate = _b[`i'.event_time] if event_time == `i'
			replace min95 = _b[`i'.event_time] - 1.96*_se[`i'.event_time] if event_time == `i'
			replace max95 = _b[`i'.event_time] + 1.96*_se[`i'.event_time] if event_time == `i'
		}
	}

	*** Counterfactual
	gen `var'_c = `var'_p - estimate
	gen `var'_cmin95 = `var'_p - min95
	gen `var'_cmax95 = `var'_p - max95

	*** Collapse and calculate the relative impact (relative to the counterfactual)
	keep event_time `var'_* estimate min95 max95 N
	sort event_time
	collapse `var'_* estimate min95 max95 N, by(event_time)

	gen gap = (`var'_p - `var'_c) / `var'_c
	gen gap_lb = (`var'_p - `var'_cmin95) / `var'_c
	gen gap_ub = (`var'_p - `var'_cmax95) / `var'_c

	export excel using "$outputpfad/`file'", sheet(`var', replace) firstrow(variables)
end


********************************************************************************************************************
*** 2. Balanced sample
********************************************************************************************************************

foreach s of global samples_sel {
	foreach o of global out_`s' {
		run_es F`o' `s'   F "rel_gap_m2_`s'"
		run_es M`o' `s'_M M "rel_gap_m2_`s'"
	}
}

