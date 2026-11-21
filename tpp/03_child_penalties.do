********************************************************************************************************************
*** Child Penalties: Child penalty event studies by main income source in the pre-birth year
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           03_child_penalties.do
*** Created:           27 October 2026
*** Last updated:      11 November 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Event studies comparing the (relative) income change of women and men around the birth of their first
***   child (balanced sample; all, married in t-1, single in t-1; women and men). Only selected outcomes per
***   sample: DSampleAll all six income types; DPreLaborInc (main income labor in pre-birth year) only
***   labor_adj and labornet_adj; DPreEntrInc (main income entrepreneurial) only selfempl_adj, busi_adj and
***   entr_adj; DPreBusiInc / DPreSEInc only busi_adj / selfempl_adj. Men use the male sample splits (suffix _M).
***
*** STRUCTURE
***   0) Outcomes per sample (globals out_<sample>), samples to run
***   1) Program run_es: one regression and Excel export
***   2) Balanced sample
***   3) Balanced sample, married in t-1
***   4) Balanced sample, single in t-1 (men: outcomes without observations are skipped)
***
*** INPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced.dta (from 02c_regsample_variables.do)
***
*** OUTPUT DATA
***   none
***
*** OUTPUT FOR RELEASE
***   YES. Regression results (coefficients, 95% CI, relative gap, N) as Excel files in $outputpfad, one sheet
***   per outcome.
***   $outputpfad/rel_gap_<sample>.xlsx (sheets: <outcome>)
***   $outputpfad/rel_gap_married_<sample>.xlsx (sheets: <outcome>)
***   $outputpfad/rel_gap_single_<sample>.xlsx (sheets: <outcome>)
***
*** VARIABLES USED (created in earlier do-files or raw data)
***   Variable               Description                                                                Source
***   DMarried_pre2          Always married and observed in t-2                                         02_sample_restrictions 
***   DPreEntrInc            Woman: main income entrepreneurial in pre-birth year                       02_sample_restrictions
***   DPreLaborInc           Woman: main income wage in pre-birth year                                  02_sample_restrictions
***   DSampleAll             Sample: all mothers                                                        02_sample_restrictions
***   DSingle_pre2           Always single and observed in t-2                                          02_sample_restrictions 
***   event_time             Years relative to birth of 1st child                                       02_sample_restrictions
***   FAlter                 Age woman at end of year                                                   01_prepare_tpp_2018_Vollerhebung
***   FinData                Woman observed in data this year                                           02_sample_restrictions
***   Jahr                   Tax year                                                                   01_prepare_tpp_2018_Vollerhebung
***   MAlter                 Age man at end of year                                                     01_prepare_tpp_2018_Vollerhebung
***   MinData                Man observed in data this year                                             02_sample_restrictions
***   DSampleAll_M           Copy of DSampleAll (for male loops)                                        02_sample_restrictions 
***   DPreLaborInc_M         Man: main income wage in pre-birth year                                    02_sample_restrictions 
***   DPreEntrInc_M          Man: main income entrepreneurial in pre-birth year                         02_sample_restrictions 
***
*** VARIABLES GENERATED IN THIS FILE
***   Variable               Description
***   VAR_p                  Linear prediction of the event-time regression
***   estimate               Estimated event-time coefficient (0 in pre-birth year)
***   min95, max95           95% confidence interval of the coefficient
***   VAR_c, _cmin95, _cmax95 Counterfactual outcome (prediction minus estimate) and its CI bounds
***   gap, gap_lb, gap_ub    Relative gap to the counterfactual (and 95% CI)
***   N                      Number of observations of the regression
********************************************************************************************************************

********************************************************************************************************************
*** 0. Outcomes per sample
********************************************************************************************************************

*** Income types (without the prefix F or M). The prefix F / M is added below.
*** Chooses which outcomes are used for which sample

global out_DSampleAll   inc_labor_adj inc_labornet_adj inc_selfempl_adj inc_busi_adj inc_agri_adj inc_entr_adj inc
global out_DPreLaborInc inc_labor_adj inc_labornet_adj inc
global out_DPreEntrInc  inc_selfempl_adj inc_busi_adj inc_entr_adj inc
global out_DPreBusiInc 	inc_busi_adj inc
global out_DPreSEInc  	inc_selfempl_adj inc


*** Samples to run
global samples_sel DSampleAll DPreLaborInc DPreEntrInc DPreBusiInc DPreSEInc



********************************************************************************************************************
*** 1. Program: one event-study regression and Excel export
********************************************************************************************************************
/*
	Estimation of child penalties.
	- load the balanced sample, keep only a subsample (if applicable), regress the outcome on event-time dummies
	  (pre-birth year omitted), controlling for age and calendar year
	- coefficients and 95% CI per event time, counterfactual, relative gap
	- export to Excel, one sheet per outcome, number of observations included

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

	*** Optional restriction (for example married / single in t-2)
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

	* find lowest and highest event_time in current sample
	qui summarize event_time
	local tmin = r(min)
	local tmax = r(max)
	
	foreach i of numlist `tmin'(1)`tmax' {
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
*** 2. Full sample (balanced t-2 to t+5)
********************************************************************************************************************

foreach s of global samples_sel {
	foreach o of global out_`s' {
		run_es F`o' `s'   F "rel_gap_`s'"
		run_es M`o' `s'_M M "rel_gap_`s'"
	}
}


********************************************************************************************************************
*** 3. Married in t-1
********************************************************************************************************************

foreach s of global samples_sel {
	foreach o of global out_`s' {
		run_es F`o' `s'   F "rel_gap_married_`s'" DMarried_pre1
		run_es M`o' `s'_M M "rel_gap_married_`s'" DMarried_pre1
	}
}


********************************************************************************************************************
*** 4. Single in t-2
********************************************************************************************************************

foreach s of global samples_sel {
	foreach o of global out_`s' {
		run_es F`o' `s'   F "rel_gap_single_`s'" DSingle_pre1
		run_es M`o' `s'_M M "rel_gap_single_`s'" DSingle_pre1
	}
}
