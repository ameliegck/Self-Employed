********************************************************************************************************************
*** Child Penalties: Reweighted child penalty event studies (self-employed reweighted to look like the employed)
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           06b_child_penalties_reweighted.do
*** Created:           25 November 2026
*** Last updated:      07 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Same event studies as in 03_child_penalties.do (balanced sample, outcome total income Finc / Minc), for the
***   self-employed (DPreEntrInc; men DPreEntrInc_M), but weighted with the cell weights w_cell from
***   06a_compute_weights.do, so that the self-employed look like the employed before birth. Standard errors are
***   clustered by household (Steuerfnr). Only persons with a weight are used. The unweighted results for the
***   employed come from 03_child_penalties.do.
***   Needs reg_sample_balanced_rw.dta, i.e. run 06a_compute_weights.do directly before.
***
*** STRUCTURE
***   0) Outcomes per sample (globals out_<sample>), samples to run
***   1) Program run_es: one weighted regression and Excel export
***   2) Balanced sample
***   Temporary data set reg_sample_balanced_rw.dta is deleted at the end
***
*** INPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced_rw.dta (from 06a_compute_weights.do)
***
*** OUTPUT DATA
***   none (reg_sample_balanced_rw.dta is deleted at the end)
***
*** OUTPUT FOR RELEASE
***   YES. Weighted regression results (coefficients, 95% CI, relative gap, N = unweighted number of
***   observations) as Excel file in $outputpfad, one sheet per outcome.
***   $outputpfad/weighted_rel_gap_DPreEntrInc (sheets: Finc, Minc)
***
*** NOTES
***   - Event times in run_es are hard-coded (8 to 15, i.e. t-2 to t+5).
***   - The collapse (means of prediction and counterfactual by event time) is weighted with w_cell.
***
*** VARIABLES USED (created in earlier do-files or raw data)
***   Variable               Description                                                                Source
***   Steuerfnr              Household ID (tax case), cluster variable                                  01_prepare_tpp_2018_Vollerhebung
***   Jahr                   Tax year                                                                   01_prepare_tpp_2018_Vollerhebung
***   event_time             Years relative to birth of 1st child (+10, birth = 10)                     02_sample_restrictions
***   FAlter, MAlter         Age woman / man at end of year                                             01_prepare_tpp_2018_Vollerhebung
***   FinData, MinData       Woman / man observed in data this year                                     02_sample_restrictions
***   Finc, Minc             Wage + entrepreneurial income woman / man, CPI-adjusted (outcome)          02_sample_restrictions
***   DPreEntrInc(_M)        Woman (man): main income entrepreneurial in pre-birth year                 02_sample_restrictions
***   w_cell_F, w_cell_M     Cell weight woman / man (employed = 1, self-employed = reweighted)         06a_compute_weights
***
*** VARIABLES GENERATED IN THIS FILE (in run_es, not saved)
***   Variable               Description
***   VAR_p                  Linear prediction of the event-time regression
***   estimate               Estimated event-time coefficient (0 in pre-birth year)
***   min95, max95           95% confidence interval of the coefficient
***   VAR_c, _cmin95, _cmax95 Counterfactual outcome (prediction minus estimate) and its CI bounds
***   gap, gap_lb, gap_ub    Relative gap to the counterfactual (and 95% CI)
***   N                      Number of observations of the regression (unweighted)
***   w_cell                 Weight of this regression (w_cell_F for women, w_cell_M for men)
********************************************************************************************************************

********************************************************************************************************************
*** 0. Outcomes per sample
********************************************************************************************************************


*** Income types (without the prefix F or M). The prefix Finc_ / Minc_ is added below.
*** DSampleAll:   all mothers / fathers                        -> all income types
*** DPreLaborInc: main income in pre-birth year is labor income -> only wage income
*** DPreEntrInc:  main income in pre-birth year is entrepr. inc. -> only self-employment, business, total entrepr.
global out_DPreEntrInc  inc

*** Samples to run
global samples_sel DPreEntrInc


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

	use "$arbeitsdatenpfad/reg_sample_balanced_rw.dta", clear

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

	*** weight of the person of this regression (woman: w_cell_F, man: w_cell_M, from 06a)
	gen w_cell = w_cell_`sex'

	*** Sample split
	keep if `sample' == 1
	keep if w_cell != . 
	
	*** Skip if there are no observations (otherwise reg stops the do-file)
	qui count
	if r(N) == 0 {
		di "No observations for `var' in sample `sample' `restrict': skipped"
		exit
	}

	*** Event-time regression
	reg `var' ib9.event_time* i.`age' i.Jahr [pw = w_cell], vce(cluster Steuerfnr)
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
	keep event_time `var'_* estimate min95 max95 N w_cell
	sort event_time
	collapse `var'_* estimate min95 max95 N [pw = w_cell], by(event_time)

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
		run_es F`o' `s'   F "weighted_rel_gap_`s'"
		run_es M`o' `s'_M M "weighted_rel_gap_`s'"
	}
}

cap erase "$arbeitsdatenpfad/reg_sample_balanced_rw.dta"

exit
