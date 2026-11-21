********************************************************************************************************************
*** Child Penalties: Child penalty event studies, extensive margin (main income source / any income by type)
***                   and intensive margin (stayers)
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           03d_child_penalties_ext_margin.do
*** Created:           27 October 2026
*** Last updated:      07 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Event studies around the first birth (balanced sample; all, married in t-1, single in t-1; women and men)
***   for the extensive margin: dummies for the main income source (labor, entrepreneurial, business,
***   self-employment), for having any income of a type and for having no income of a type.
***   Per sample only selected outcomes are used (globals out_<sample>). Men use the male sample splits
***   (suffix _M).
***   In addition (intensive margin): event studies of income only for "stayers", i.e. persons who report the
***   same main income source (stay_<src>) / any income of the same type (stay_any<src>) in every year from t+1
***   to t+5 (birth year excluded).
***   Current run (section 0): sample DSampleAll only; extensive margin with all 8 dummies; intensive margin with
***   outcome Finc / Minc for stayers (Fstay_all / Mstay_all and Fstay_anyall / Mstay_anyall).
***
*** STRUCTURE
***   0) Outcome dummies and stayer dummies for women (F) and men (M), save data set; outcomes and stayer
***      definitions per sample (globals out_<sample>, stay_<sample>, stay_any<sample>, outstay_<sample>)
***   1a) Program run_es: one regression and Excel export (extensive margin)
***   1b) Program run_es_int_only: one regression for stayers only and Excel export (intensive margin)
***   2) Balanced sample: extensive margin (dummies as outcome)
***   2) Balanced sample: intensive margin, stayers by main income source and by any income of the source
***   Temporary data set reg_sample_balanced_extmargin.dta is deleted at the end
***
*** INPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced.dta (from 02c_regsample_variables.do)
***
*** OUTPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced_extmargin.dta (reg_sample_balanced + dummies of section 0; temporary,
***   deleted at the end of the file)
***
*** OUTPUT FOR RELEASE
***   YES. Regression results (coefficients, 95% CI, relative gap, N) as Excel files in $outputpfad, one sheet
***   per outcome. Files start with "ext_" so they do not mix with the files of 03_child_penalties.do.
***   $outputpfad/ext_rel_gap_<sample>      (sheets: <outcome>, extensive margin)
***   $outputpfad/int_main_rel_gap_<sample> (sheets: <outcome>, stayers main income source)
***   $outputpfad/int_any_rel_gap_<sample>  (sheets: <outcome>, stayers any income of the source)
***   Current run: <sample> = DSampleAll; ext_ sheets Fmainlabor ... Manyselfempl (16 sheets), int_ sheets
***   Finc and Minc.
***
*** VARIABLES USED (created in earlier do-files or raw data)
***   Variable               Description                                                                Source
***   d_Fmainbusi            Woman: main income is business (yearly)                                    02_sample_restrictions
***   d_Fmainselfemp         Woman: main income is self-employment (yearly)                             02_sample_restrictions
***   d_Mmainbusi            Man: main income is business (yearly)                                      02_sample_restrictions
***   d_Mmainselfemp         Man: main income is self-employment (yearly)                               02_sample_restrictions
***   DMarried_pre1          Married in t-1                                                             02_sample_restrictions
***   DPreBusiInc(_M)        Woman (man): main income business in pre-birth year                        02_sample_restrictions
***   DPreEntrInc(_M)        Woman (man): main income entrepreneurial in pre-birth year                 02_sample_restrictions
***   DPreLaborInc(_M)       Woman (man): main income wage in pre-birth year                            02_sample_restrictions
***   DPreSEInc(_M)          Woman (man): main income self-employment in pre-birth year                 02_sample_restrictions
***   DSampleAll(_M)         Sample: all mothers (copy for male loops)                                  02_sample_restrictions
***   DSingle_pre1           Single in t-1                                                              02_sample_restrictions
***   Steuerfnr              Household ID (tax case)                                                    01_prepare_tpp_2018_Vollerhebung
***   Finc, Minc             Wage + entrepreneurial income woman / man, CPI-adjusted (outcome stayers)  02_sample_restrictions
***   event_time             Years relative to birth of 1st child (+10, birth = 10)                     02_sample_restrictions
***   FAlter, MAlter         Age woman / man at end of year                                             01_prepare_tpp_2018_Vollerhebung
***   Finc_*_adj, Minc_*_adj Income by type (labor, entr, busi, selfempl), CPI-adjusted                 01_prepare_tpp_2018_Vollerhebung
***   FinData, MinData       Woman / man observed in data this year                                     02_sample_restrictions
***   Fmainincome            Main income woman (1 wage, 2 entrepr., 3 capital, 4 none)                  02_sample_restrictions
***   Mmainincome            Main income man (1 wage, 2 entrepr., 3 capital, 4 none)                    02_sample_restrictions
***   Jahr                   Tax year                                                                   01_prepare_tpp_2018_Vollerhebung
***
*** VARIABLES GENERATED IN THIS FILE (each for woman F and man M)
***   Variable               Description
***   F/Mmainlabor           Main income is wage
***   F/Mmainentr            Main income is entrepreneurial
***   F/Mmainbusi            Main income is business
***   F/Mmainselfemp         Main income is self-employment
***   F/Manylabor            Any wage income (not 0, not missing)
***   F/Manyentr             Any entrepreneurial income
***   F/Manybusi             Any business income
***   F/Manyselfempl         Any self-employment income
***   F/Mnolabor             No wage income (0 or missing)
***   F/Mnoentr              No entrepreneurial income
***   F/Mnobusi              No business income
***   F/Mnoselfempl          No self-employment income
***   F/Mstay_<src>          Main income is <src> in every year t+1 to t+5 (src = labor, entr, busi, selfempl)
***   F/Mstay_any<src>       Any income of type <src> in every year t+1 to t+5
***   F/Mstay_all            Stayer: employed in t-1 and stay_labor, or self-employed in t-1 and stay_entr
***   F/Mstay_anyall         As F/Mstay_all, with stay_anylabor / stay_anyentr
***   In run_es and run_es_int_only (not saved): VAR_p, estimate, min95, max95, VAR_c, _cmin95, _cmax95, gap, gap_lb, gap_ub, N
********************************************************************************************************************


********************************************************************************************************************
*** 0. Outcome dummies and outcomes per sample
********************************************************************************************************************

*** dummies for women AND men; names start with F / M, then the outcome type.
*** They are saved in a data set, because run_es loads the data again in every call.

use "$arbeitsdatenpfad/reg_sample_balanced.dta", clear

*** Main income source (labor / entrepreneurial: from the main income variable of 02, same for F and M)
gen Fmainlabor = (Fmainincome == 1)
gen Mmainlabor = (Mmainincome == 1)

gen Fmainentr  = (Fmainincome == 2)
gen Mmainentr  = (Mmainincome == 2)

*** Main income business / self-employment (copies of the dummies from 02, renamed so they start with F / M)
clonevar Fmainbusi    = d_Fmainbusi
clonevar Mmainbusi    = d_Mmainbusi
clonevar Fmainselfempl = d_Fmainselfemp
clonevar Mmainselfempl = d_Mmainselfemp

*** Any income of this type (income not 0 and not missing)
gen Fanylabor    = (Finc_labor_adj != 0 & Finc_labor_adj != .)
gen Manylabor    = (Minc_labor_adj != 0 & Minc_labor_adj != .)

gen Fanyentr     = (Finc_entr_adj != 0 & Finc_entr_adj != .)
gen Manyentr     = (Minc_entr_adj != 0 & Minc_entr_adj != .)

gen Fanybusi     = (Finc_busi_adj != 0 & Finc_busi_adj != .)
gen Manybusi     = (Minc_busi_adj != 0 & Minc_busi_adj != .)

gen Fanyselfempl = (Finc_selfempl_adj != 0 & Finc_selfempl_adj != .)
gen Manyselfempl = (Minc_selfempl_adj != 0 & Minc_selfempl_adj != .)

*** No income of this type (income 0 or missing)
gen Fnolabor     = (Finc_labor_adj == 0 | Finc_labor_adj == .)
gen Mnolabor     = (Minc_labor_adj == 0 | Minc_labor_adj == .)

gen Fnoentr      = (Finc_entr_adj == 0 | Finc_entr_adj == .)
gen Mnoentr      = (Minc_entr_adj == 0 | Minc_entr_adj == .)

gen Fnobusi      = (Finc_busi_adj == 0 | Finc_busi_adj == .)
gen Mnobusi      = (Minc_busi_adj == 0 | Minc_busi_adj == .)

gen Fnoselfempl  = (Finc_selfempl_adj == 0 | Finc_selfempl_adj == .)
gen Mnoselfempl  = (Minc_selfempl_adj == 0 | Minc_selfempl_adj == .)

*** Labels
label variable Fmainlabor	"Haupteinkommen Lohn -Frau-"
label variable Mmainlabor	"Haupteinkommen Lohn -Mann-"
label variable Fmainentr	"Haupteinkommen unternehmerisch -Frau-"
label variable Mmainentr	"Haupteinkommen unternehmerisch -Mann-"
label variable Fmainbusi	"Haupteinkommen Gewerbe -Frau-"
label variable Mmainbusi	"Haupteinkommen Gewerbe -Mann-"
label variable Fmainselfempl	"Haupteinkommen selbständige Arbeit -Frau-"
label variable Mmainselfempl	"Haupteinkommen selbständige Arbeit -Mann-"
label variable Fanylabor	"Lohneinkommen vorhanden -Frau-"
label variable Manylabor	"Lohneinkommen vorhanden -Mann-"
label variable Fanyentr		"Unternehmerisches Einkommen vorhanden -Frau-"
label variable Manyentr		"Unternehmerisches Einkommen vorhanden -Mann-"
label variable Fanybusi		"Einkommen aus Gewerbe vorhanden -Frau-"
label variable Manybusi		"Einkommen aus Gewerbe vorhanden -Mann-"
label variable Fanyselfempl	"Einkommen aus selbständiger Arbeit vorhanden -Frau-"
label variable Manyselfempl	"Einkommen aus selbständiger Arbeit vorhanden -Mann-"
label variable Fnolabor		"Kein Lohneinkommen -Frau-"
label variable Mnolabor		"Kein Lohneinkommen -Mann-"
label variable Fnoentr		"Kein unternehmerisches Einkommen -Frau-"
label variable Mnoentr		"Kein unternehmerisches Einkommen -Mann-"
label variable Fnobusi		"Kein Einkommen aus Gewerbe -Frau-"
label variable Mnobusi		"Kein Einkommen aus Gewerbe -Mann-"
label variable Fnoselfempl	"Kein Einkommen aus selbständiger Arbeit -Frau-"
label variable Mnoselfempl	"Kein Einkommen aus selbständiger Arbeit -Mann-"

*** Stayers: Still report income from same source in every year from t+1 to t+5 (exclude birth year)

foreach sx in F M {
	foreach src in labor entr busi selfempl {
		cap drop temp 
		cap drop count
		gen temp = (`sx'main`src' == 1 & inrange(event_time, 11, 15))
		bys Steuerfnr: egen count = total(temp)
		bys Steuerfnr: gen `sx'stay_`src' = (count == 5)
		drop temp count
	}
}


foreach sx in F M {
	foreach src in labor entr busi selfempl {
		cap drop temp 
		cap drop count
		gen temp = (`sx'any`src' == 1 & inrange(event_time, 11, 15))
		bys Steuerfnr: egen count = total(temp)
		bys Steuerfnr: gen `sx'stay_any`src' = (count == 5)
		drop temp count
	}
}

gen Fstay_all = (DPreLaborInc == 1 & Fstay_labor == 1) | (DPreEntrInc == 1 & Fstay_entr == 1)
gen Mstay_all = (DPreLaborInc_M == 1 & Mstay_labor == 1) | (DPreEntrInc_M == 1 & Mstay_entr == 1)

gen Fstay_anyall = (DPreLaborInc == 1 & Fstay_anylabor == 1) | (DPreEntrInc == 1 & Fstay_anyentr == 1)
gen Mstay_anyall = (DPreLaborInc_M == 1 & Mstay_anylabor == 1) | (DPreEntrInc_M == 1 & Mstay_anyentr == 1)


*** Save the data set used by run_es
compress
save "$arbeitsdatenpfad/reg_sample_balanced_extmargin.dta", replace


*** Outcome types (without the prefix F or M). The prefix F / M is added when run_es is called.
*** Chooses which outcomes are used for which sample

// dummies for main income source of one of these types; dummies for any income of one of these types
global out_DSampleAll   mainlabor mainentr mainbusi mainselfempl anylabor anyentr anybusi anyselfempl

// dummies for still keeping the same main income source as in the pre-birth year; any / no income of the source
global out_DPreLaborInc mainlabor    anylabor    
global out_DPreEntrInc  mainentr     anyentr     
global out_DPreBusiInc  mainbusi     anybusi     
global out_DPreSEInc    mainselfempl  anyselfempl 

*** Samples to run
global samples_sel DSampleAll

*** global stayers
global stay_DSampleAll stay_all
global stay_DPreLaborInc stay_labor
global stay_DPreEntrInc stay_entr
global stay_DPreBusiInc stay_busi
global stay_DPreSEInc stay_selfempl


*** global stayers
global stay_anyDSampleAll stay_anyall
global stay_anyDPreLaborInc stay_anylabor
global stay_anyDPreEntrInc stay_anyentr
global stay_anyDPreBusiInc stay_anybusi
global stay_anyDPreSEInc stay_anyselfempl


*** global outcomes stayers

global outstay_DSampleAll inc
global outstay_DPreLaborInc inc inc_labor_adj
global outstay_DPreEntrInc inc inc_entr_adj
global outstay_DPreBusiInc inc inc_busi_adj
global outstay_DPreSEInc inc inc_selfempl_adj




********************************************************************************************************************
*** 1a. Program: one event-study regression and Excel export
*** Measures Dummy as Outcome, e.g. drop out of Sample / Employment
********************************************************************************************************************
/*
	Estimation of child penalties.
	- load the balanced sample, keep only a subsample (if applicable), regress the outcome on event-time dummies
	  (pre-birth year omitted), controlling for age and calendar year
	- coefficients and 95% CI per event time, counterfactual, relative gap
	- export to Excel, one sheet per outcome, number of observations included

	Arguments:
	  var      outcome variable (e.g. Fmainlabor)
	  sample   sample-split variable (women: e.g. DPreLaborInc, men: e.g. DPreLaborInc_M)
	  sex      F = woman (controls for FAlter, keeps FinData == 1), M = man (MAlter, MinData == 1)
	  file     name of the Excel file in $outputpfad
	  restrict optional: additional sample restriction (e.g. DMarried_pre1), keep if == 1
*/

capture program drop run_es
program define run_es
	args var sample sex file restrict

	*** data set with the outcome dummies of section 0
	use "$arbeitsdatenpfad/reg_sample_balanced_extmargin.dta", clear

	*** Optional restriction (for example married / single in t-1)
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
*** 1b. Program: event-study regression for people that keep income from that source and Excel export
*** Intensive Margin Estimations
********************************************************************************************************************
/*
	Estimation of child penalties.
	- load the balanced sample, keep only a subsample (if applicable), regress the outcome on event-time dummies
	  (pre-birth year omitted), controlling for age and calendar year
	- coefficients and 95% CI per event time, counterfactual, relative gap
	- export to Excel, one sheet per outcome, number of observations included

	Arguments:
	  var      outcome variable (e.g. Fmainlabor)
	  sample   sample-split variable (women: e.g. DPreLaborInc, men: e.g. DPreLaborInc_M)
	  sex      F = woman (controls for FAlter, keeps FinData == 1), M = man (MAlter, MinData == 1)
	  file     name of the Excel file in $outputpfad
	  restrict optional: additional sample restriction (e.g. DMarried_pre1), keep if == 1
*/

capture program drop run_es_int_only
program define run_es_int_only
	args var sample sex file stay restrict

	*** data set with the outcome dummies of section 0
	use "$arbeitsdatenpfad/reg_sample_balanced_extmargin.dta", clear

	*** Optional restriction (for example married / single in t-1)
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

	*** Only stayers
	keep if `sex'`stay' == 1
	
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
*** 2. Full sample (balanced t-2 to t+5): Measures drop out (extensive margin)
********************************************************************************************************************

foreach s of global samples_sel {
	foreach o of global out_`s' {
		run_es F`o' `s'   F "ext_rel_gap_`s'"
		run_es M`o' `s'_M M "ext_rel_gap_`s'"
	}
}

********************************************************************************************************************
*** 2. Full sample (balanced t-2 to t+5): Measures intensive margin response
********************************************************************************************************************

foreach s of global samples_sel {
	foreach o of global outstay_`s' {
		run_es_int_only F`o' `s'   F "int_main_rel_gap_`s'" ${stay_`s'}
		run_es_int_only M`o' `s'_M M "int_main_rel_gap_`s'" ${stay_`s'}
	}
}


foreach s of global samples_sel {
	foreach o of global outstay_`s' {
		run_es_int_only F`o' `s'   F "int_any_rel_gap_`s'" ${stay_any`s'}
		run_es_int_only M`o' `s'_M M "int_any_rel_gap_`s'" ${stay_any`s'}
	}
}

cap erase "$arbeitsdatenpfad/reg_sample_balanced_extmargin.dta"

exit
