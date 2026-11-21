********************************************************************************************************************
*** Child Penalties: Child penalties of the spouses, selected outcomes per sample
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           05_spouses.do
*** Created:           27 October 2026
*** Last updated:      30 October 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Event studies as in 03_child_penalties.do. The sample is split by the spouses' type of income.
***
*** STRUCTURE
***   0) Outcomes per sample (globals out_<sample>)
***   1) Program run_sp: one regression for married couples and Excel export
***   2) Response of the husbands by employment type of both spouses
***   3) Response of the wives by employment type of both spouses
***   4) Income shares: response of the husbands (husband earns more / less)
***   5) Income shares: response of the wives (husband earns more / less)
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
***   Husbands: $outputpfad/<SEwoman|EMPLwoman>_<allmen|SEmen|EMPLmen>_<sample>.xlsx
***   Wives:    $outputpfad/<SEman|EMPLman>_<allwomen|SEwomen|EMPLwomen>_<sample>.xlsx
***   (sections 4 and 5, income shares by who earns more, are commented out)
***
*** NOTES
***   - All regressions keep only years in which the person is observed (MinData == 1 / FinData == 1), like all
***     other regressions.
***
*** VARIABLES USED (created in earlier do-files or raw data)
***   Variable               Description                                                                Source
***   DMarried_pre2          Always married and observed in t-2                                         02_sample_restrictions 
***   DPreEntrInc            Woman: main income entrepreneurial in pre-birth year                       02_sample_restrictions
***   DPreLaborInc           Woman: main income wage in pre-birth year                                  02_sample_restrictions
***   DSampleAll             Sample: all mothers                                                        02_sample_restrictions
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
*** 1. Program: one event-study regression for couples married in t-2 and Excel export
********************************************************************************************************************
/*
	Same estimation as in 05_spouses.do:
	- load the balanced sample and keep couples married in t-2 (as reg_sample_spouses.dta in 05)
	- keep the group of couples (cond), the observed person and the sample split
	- regress the outcome on event-time dummies (pre-birth year omitted), controlling for age and calendar year
	- coefficients and 95% CI per event time, counterfactual, relative gap; export to Excel (one sheet per outcome)

	Arguments:
	  var      outcome variable (e.g. Minc_labor_adj)
	  sample   sample-split variable (husbands: e.g. DPreLaborInc_M, wives: e.g. DPreLaborInc)
	  sex      F = wife (controls for FAlter, keeps FinData == 1), M = husband (MAlter, MinData == 1)
	  file     name of the Excel file in $outputpfad
	  cond     condition for the group of couples, e.g. "DFmainSE_pre == 1 & DMmainSE_pre == 0"

	Groups (variables from 02_sample_restrictions.do):
	  DFmainSE_pre = 1: wife has entrepreneurial main income in t-2 and t-1 (SE), 0: not SE
	  DMmainSE_pre = 1: husband has entrepreneurial main income in t-2 and t-1 (SE), 0: not SE
	  DMearnsmore  = 1: husband earns more than wife in t-2 and t-1, 0: less or the same
*/
capture program drop run_sp
program define run_sp
	args var sample sex file cond

	use "$arbeitsdatenpfad/reg_sample_balanced.dta", clear

	*** Couples married in t-2 (as in 05_spouses.do)
	keep if DMarried_pre2 == 1

	*** Group of couples
	keep if `cond'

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
		di "No observations for `var' in sample `sample' (`cond'): skipped"
		exit
	}

	*** Event-time regression
	reg `var' ib9.event_time* i.`age' i.Jahr, r
	predict `var'_p, xb // linear prediction

	*** Save regression coefficients as variables
	* names of the confidence interval columns
	* (lower / upper bound of the 95% confidence interval)
	gen estimate = .
	gen ci_l95 = .
	gen ci_u95 = .
	gen N = e(N) // number of observations per regression

	replace estimate = 0 if event_time == 9
	replace ci_l95 = 0 if event_time == 9
	replace ci_u95 = 0 if event_time == 9

	* find lowest and highest event_time in current sample
	qui summarize event_time
	local tmin = r(min)
	local tmax = r(max)
	
	foreach i of numlist `tmin'(1)`tmax' {
		if `i' ~= 9 {
			replace estimate = _b[`i'.event_time] if event_time == `i'
			replace ci_l95 = _b[`i'.event_time] - 1.96*_se[`i'.event_time] if event_time == `i'
			replace ci_u95 = _b[`i'.event_time] + 1.96*_se[`i'.event_time] if event_time == `i'
		}
	}

	*** Counterfactual
	gen `var'_c = `var'_p - estimate
	gen `var'_cmin95 = `var'_p - ci_l95
	gen `var'_cmax95 = `var'_p - ci_u95

	*** Collapse and calculate the relative impact (relative to the counterfactual)
	keep event_time `var'_* estimate ci_l95 ci_u95 N
	sort event_time
	collapse `var'_* estimate ci_l95 ci_u95 N, by(event_time)

	gen gap = (`var'_p - `var'_c) / `var'_c
	gen gap_lb = (`var'_p - `var'_cmin95) / `var'_c
	gen gap_ub = (`var'_p - `var'_cmax95) / `var'_c

	export excel using "$outputpfad/`file'", sheet(`var', replace) firstrow(variables)
end


********************************************************************************************************************
*** 2. Response of the HUSBANDS by employment type of both spouses
********************************************************************************************************************

foreach s of global samples_sel {
	foreach o of global out_`s' {

		* a) wife SE
		run_sp M`o' `s'_M M "SEwoman_allmen_`s'"		     "DPreEntrInc == 1"
		run_sp M`o' `s'_M M "SEwoman_SEmen_`s'"     		 "DPreEntrInc == 1 & DPreEntrInc_M == 1"
		run_sp M`o' `s'_M M "SEwoman_EMPLmen_`s'"   		 "DPreEntrInc == 1 & DPreLaborInc_M == 1"

		* b) wife not SE
		run_sp M`o' `s'_M M "EMPLwoman_allmen_`s'"  		  "DPreEntrInc == 0"
		run_sp M`o' `s'_M M "EMPLwoman_SEmen_`s'"   		  "DPreEntrInc == 0 & DPreEntrInc_M == 1"
		run_sp M`o' `s'_M M "EMPLwoman_EMPLmen_`s'"			  "DPreEntrInc == 0 & DPreLaborInc_M == 1"
	}
}


********************************************************************************************************************
*** 3. Response of the WIVES by employment type of both spouses
********************************************************************************************************************

foreach s of global samples_sel {
	foreach o of global out_`s' {

		* a) husband SE
		run_sp F`o' `s' F "SEman_allwomen_`s'"            "DPreEntrInc_M == 1"
		run_sp F`o' `s' F "SEman_SEwomen_`s'"             "DPreEntrInc_M == 1 & DPreEntrInc == 1"
		run_sp F`o' `s' F "SEman_EMPLwomen_`s'"           "DPreEntrInc_M == 1 & DPreLaborInc == 1"

		* b) husband not SE
		run_sp F`o' `s' F "EMPLman_allwomen_`s'"          "DPreEntrInc_M == 0"
		run_sp F`o' `s' F "EMPLman_SEwomen_`s'"           "DPreEntrInc_M == 0 & DPreEntrInc == 1"
		run_sp F`o' `s' F "EMPLman_EMPLwomen_`s'"         "DPreEntrInc_M == 0 & DPreLaborInc == 1"
	}
}


********************************************************************************************************************
*** 4. Income shares in the household: response of the HUSBANDS by who earns more
********************************************************************************************************************
/*
foreach s of global samples_sel {
	foreach o of global out_`s' {

		* a) all wives
		run_sp Minc_`o' `s'_M M "sel_husband_wall_Mearnsmore_`s'"    "DMearnsmore == 1"
		run_sp Minc_`o' `s'_M M "sel_husband_wall_Mearnsless_`s'"    "DMearnsmore == 0"

		* b) wife SE
		run_sp Minc_`o' `s'_M M "sel_husband_wSE_Mearnsmore_`s'"     "DFmainSE_pre == 1 & DMearnsmore == 1"
		run_sp Minc_`o' `s'_M M "sel_husband_wSE_Mearnsless_`s'"     "DFmainSE_pre == 1 & DMearnsmore == 0"

		* c) wife not SE
		run_sp Minc_`o' `s'_M M "sel_husband_wnotSE_Mearnsmore_`s'"  "DFmainSE_pre == 0 & DMearnsmore == 1"
		run_sp Minc_`o' `s'_M M "sel_husband_wnotSE_Mearnsless_`s'"  "DFmainSE_pre == 0 & DMearnsmore == 0"
	}
}


********************************************************************************************************************
*** 5. Income shares in the household: response of the WIVES by who earns more
********************************************************************************************************************

foreach s of global samples_sel {
	foreach o of global out_`s' {

		* a) all wives
		run_sp Finc_`o' `s' F "sel_wife_wall_Mearnsmore_`s'"         "DMearnsmore == 1"
		run_sp Finc_`o' `s' F "sel_wife_wall_Mearnsless_`s'"         "DMearnsmore == 0"

		* b) wife SE
		run_sp Finc_`o' `s' F "sel_wife_wSE_Mearnsmore_`s'"          "DFmainSE_pre == 1 & DMearnsmore == 1"
		run_sp Finc_`o' `s' F "sel_wife_wSE_Mearnsless_`s'"          "DFmainSE_pre == 1 & DMearnsmore == 0"

		* c) wife not SE
		run_sp Finc_`o' `s' F "sel_wife_wnotSE_Mearnsmore_`s'"       "DFmainSE_pre == 0 & DMearnsmore == 1"
		run_sp Finc_`o' `s' F "sel_wife_wnotSE_Mearnsless_`s'"       "DFmainSE_pre == 0 & DMearnsmore == 0"
	}
}
*/