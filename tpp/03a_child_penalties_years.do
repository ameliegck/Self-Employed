********************************************************************************************************************
*** Child Penalties: Child penalty event studies by birth cohort of the first child
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           03a_child_penalties_years.do
*** Created:           27 October 2026
*** Last updated:      07 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Same event studies as in 03_child_penalties.do (balanced sample, women and men), separately for three birth
***   cohorts of the first child: births before 2007 (2004-2006), 2007-2010 and 2011 or later (2011-2013).
***   Sample and outcomes are chosen in section 0 (current run: sample DPreEntrInc = main income entrepreneurial
***   in the pre-birth year, outcome total income Finc / Minc). Men use the male sample splits (suffix _M).
***   Before the split, the main income dummies business / self-employment (d_F/Mmainbusi, d_F/Mmainselfemp) and
***   the sample dummies DPreSEInc(_M) / DPreBusiInc(_M) are corrected in memory (as in 02c).
***
*** STRUCTURE
***   0) Outcomes per sample (globals out_<sample>), samples to run; load data, correct the business /
***      self-employment dummies, save three cohort data sets (early, middle, late)
***   1) Program run_es: one regression and Excel export (first argument = cohort data set)
***   2) Birth years 2004-2006
***   3) Birth years 2007-2010
***   4) Birth years 2011-2013
***   Temporary cohort data sets are deleted at the end
***
*** INPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced.dta (from 02c_regsample_variables.do)
***
*** OUTPUT DATA (temporary, deleted at the end of the file)
***   $arbeitsdatenpfad/reg_sample_balanced_early.dta  (by_child1 < 2007)
***   $arbeitsdatenpfad/reg_sample_balanced_middle.dta (by_child1 2007-2010)
***   $arbeitsdatenpfad/reg_sample_balanced_late.dta   (by_child1 >= 2011)
***
*** OUTPUT FOR RELEASE
***   YES. Regression results (coefficients, 95% CI, relative gap, N) as Excel files in $outputpfad, one sheet
***   per outcome (current run: sheets Finc and Minc).
***   $outputpfad/04_06_rel_gap_<sample> (sheets: <outcome>)
***   $outputpfad/07_10_rel_gap_<sample> (sheets: <outcome>)
***   $outputpfad/11_13_rel_gap_<sample> (sheets: <outcome>)
***   Current run: <sample> = DPreEntrInc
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
***   Finc_busi_adj          Business income woman, CPI-adjusted                                        01_prepare_tpp_2018_Vollerhebung
***   Finc_selfempl_adj      Self-employment income woman, CPI-adjusted                                 01_prepare_tpp_2018_Vollerhebung
***   Minc_busi_adj          Business income man, CPI-adjusted                                          01_prepare_tpp_2018_Vollerhebung
***   Minc_selfempl_adj      Self-employment income man, CPI-adjusted                                   01_prepare_tpp_2018_Vollerhebung
***   Fmainincome            Main income woman (1 wage, 2 entrepr., 3 capital, 4 none)                  02_sample_restrictions
***   Mmainincome            Main income man (1 wage, 2 entrepr., 3 capital, 4 none)                    02_sample_restrictions
***   d_Fmainentr            Woman: main income is entrepreneurial (yearly)                             02_sample_restrictions
***   d_Mmainentr            Man: main income is entrepreneurial (yearly)                               02_sample_restrictions
***   DPreEntrInc(_M)        Woman (man): main income entrepreneurial in pre-birth year                 02_sample_restrictions
***
*** VARIABLES CHANGED IN THIS FILE (in memory and in the temporary cohort data sets only)
***   Variable               Description
***   d_Fmainbusi            Woman: main income is business (yearly; 1 if entr. and busi >= selfempl)
***   d_Fmainselfemp         Woman: main income is self-employment (yearly; 1 if entr. and busi < selfempl)
***   d_Mmainbusi            Man: main income is business (as for the woman)
***   d_Mmainselfemp         Man: main income is self-employment (as for the woman)
***   DPreSEInc(_M)          Woman (man): main income self-employment in pre-birth year
***   DPreBusiInc(_M)        Woman (man): main income business in pre-birth year
***
*** VARIABLES GENERATED IN THIS FILE (in run_es, not saved)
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
global out_DPreLaborInc inc
global out_DPreEntrInc  inc
global out_DPreBusiInc 	inc
global out_DPreSEInc  	inc


*** Samples to run
global samples_sel DPreEntrInc


use "$arbeitsdatenpfad/reg_sample_balanced.dta", clear


// correct the business / self-employment dummies (all 0 in 02)
	
	replace d_Fmainbusi = 1 if d_Fmainentr == 1 &  Finc_busi_adj >= Finc_selfempl_adj
	replace d_Fmainbusi = . if FinData == .

	replace d_Fmainselfemp = 1 if d_Fmainentr == 1 &  Finc_busi_adj < Finc_selfempl_adj
	replace d_Fmainselfemp = . if FinData == .

	replace d_Mmainbusi = 1 if d_Mmainentr == 1 &  Minc_busi_adj >= Minc_selfempl_adj
	replace d_Mmainbusi = . if MinData == .

	replace d_Mmainselfemp = 1 if d_Mmainentr == 1 &  Minc_busi_adj < Minc_selfempl_adj
	replace d_Mmainselfemp = . if MinData == .

	replace DPreSEInc = 1 if Fmainincome == 2 & d_Fmainselfemp == 1
	replace DPreSEInc = 0 if Jahr < (by_child1 - 1)
	replace DPreSEInc = 0 if Jahr > (by_child1 - 1)
	bys Steuerfnr: ereplace DPreSEInc = max(DPreSEInc)

	replace DPreBusiInc = 1 if Fmainincome == 2 & d_Fmainbusi == 1
	replace DPreBusiInc = 0 if Jahr < (by_child1 - 1)
	replace DPreBusiInc = 0 if Jahr > (by_child1 - 1)
	bys Steuerfnr: ereplace DPreBusiInc = max(DPreBusiInc)

	replace DPreSEInc_M = 1 if Mmainincome == 2 & d_Mmainselfemp == 1
	replace DPreSEInc_M = 0 if Jahr < (by_child1 - 1)
	replace DPreSEInc_M = 0 if Jahr > (by_child1 - 1)
	bys Steuerfnr: ereplace DPreSEInc_M = max(DPreSEInc_M)

	replace DPreBusiInc_M = 1 if Mmainincome == 2 & d_Mmainbusi == 1
	replace DPreBusiInc_M = 0 if Jahr < (by_child1 - 1)
	replace DPreBusiInc_M = 0 if Jahr > (by_child1 - 1)
	bys Steuerfnr: ereplace DPreBusiInc_M = max(DPreBusiInc_M)

	
	preserve
		keep if by_child1 < 2007
		save "$arbeitsdatenpfad/reg_sample_balanced_early.dta", replace
	restore

	preserve
		keep if by_child1 >= 2007 & by_child1 <= 2010
		save "$arbeitsdatenpfad/reg_sample_balanced_middle.dta", replace
	restore	
	
	preserve
		keep if by_child1 >= 2011
		save "$arbeitsdatenpfad/reg_sample_balanced_late.dta", replace
	restore	
	
	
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
	args data var sample sex file restrict
	use "$arbeitsdatenpfad/`data'", clear
	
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
*** 2. Birth Years 2004-2006
********************************************************************************************************************

foreach s of global samples_sel {
	foreach o of global out_`s' {
		run_es "reg_sample_balanced_early.dta" F`o' `s'   F "04_06_rel_gap_`s'"
		run_es "reg_sample_balanced_early.dta" M`o' `s'_M M "04_06_rel_gap_`s'"
	}
}

********************************************************************************************************************
*** 3. Birth Years 2007-2010
********************************************************************************************************************

foreach s of global samples_sel {
	foreach o of global out_`s' {
		run_es "reg_sample_balanced_middle.dta" F`o' `s'   F "07_10_rel_gap_`s'"
		run_es "reg_sample_balanced_middle.dta" M`o' `s'_M M "07_10_rel_gap_`s'"
	}
}

********************************************************************************************************************
*** 4. Birth Years 2011-2013
********************************************************************************************************************

foreach s of global samples_sel {
	foreach o of global out_`s' {
		run_es "reg_sample_balanced_late.dta" F`o' `s'   F "11_13_rel_gap_`s'"
		run_es "reg_sample_balanced_late.dta" M`o' `s'_M M "11_13_rel_gap_`s'"
	}
}

cap erase "$arbeitsdatenpfad/reg_sample_balanced_early.dta"
cap erase "$arbeitsdatenpfad/reg_sample_balanced_middle.dta"
cap erase "$arbeitsdatenpfad/reg_sample_balanced_late.dta"
