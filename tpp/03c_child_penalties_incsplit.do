********************************************************************************************************************
*** Child Penalties: Child penalty event studies split by income before birth
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           03c_child_penalties_incsplit.do
*** Created:           25 November 2026
*** Last updated:      07 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Same event studies as in 03_child_penalties.do (balanced sample, outcome total income Finc / Minc), for
***   the employed (DPreLaborInc) and the self-employed (DPreEntrInc), women and men, but split by own income
***   BEFORE the first birth. Possible splits (choose in section 0):
***     cut   below / above a fixed amount in EUR ($inc_cut)
***     mean  below / above the mean
***     med   below / above the median
***     q5    quintiles
***     q10   deciles
***   Mean, median, quintiles and deciles are computed within each group (employed / self-employed) and within
***   sex, with one value per person (so persons are not weighted by their number of years).
***   No split by marital status.
***
*** STRUCTURE
***   0) Settings: splits, cut-off, income measure
***   1) Income before birth and split groups (one value per person, within group and sex); save small data set
***   2) Program run_es_split: one regression for one income group and Excel export
***   3) Event studies for all splits, groups, samples and both sexes
***
*** INPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced.dta (from 02c_regsample_variables.do)
***
*** OUTPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced_incsplit.dta (only the variables needed here + split groups)
***
*** OUTPUT FOR RELEASE
***   YES. Regression results (coefficients, 95% CI, relative gap, N, mean income before birth of the group) as
***   Excel files in $outputpfad, one file per sample, sex and split, one sheet per income group (g1 = lowest):
***   $outputpfad/incsplit_<sample>_<F/M>_<split>.xlsx (sheets g1, g2, ...)
***   Current run (section 0: splits = q10, samples = Entr):
***   $outputpfad/incsplit_DPreEntrInc_F_q10 (sheets g1 to g10)
***   $outputpfad/incsplit_DPreEntrInc_M_q10 (sheets g1 to g10)
***   The cut-offs of the groups (min / max) are only shown in the log and are NOT for release (single values).
***
*** VARIABLES USED (created in earlier do-files)
***   Variable               Description                                                                Source
***   Steuerfnr              Household ID (tax case)                                                    01_prepare_tpp_2018_Vollerhebung
***   Jahr                   Tax year                                                                   01_prepare_tpp_2018_Vollerhebung
***   event_time             Years relative to birth of 1st child (+10, birth = 10)                     02_sample_restrictions
***   Finc, Minc             Wage + entrepreneurial income woman / man, CPI-adjusted                    02_sample_restrictions
***   FAlter, MAlter         Age woman / man at end of year                                             01_prepare_tpp_2018_Vollerhebung
***   FinData, MinData       Woman / man observed in data this year                                     02_sample_restrictions
***   DPreLaborInc(_M)       Woman (man): main income wage in pre-birth year                            02_sample_restrictions
***   DPreEntrInc(_M)        Woman (man): main income entrepreneurial in pre-birth year                 02_sample_restrictions
***
*** VARIABLES GENERATED IN THIS FILE
***   Variable               Description
***   Finc_pre, Minc_pre     Own income before birth (t-1, or mean over t-2 and t-1, see section 0)
***   <F/M>g_<Labor/Entr>_<split>
***                          Income group of the woman (F) / man (M) in the employed (Labor) / self-employed
***                          (Entr) sample, e.g. Fg_Entr_q5 = quintile (1-5) of self-employed women;
***                          cut, mean, med: 1 = below, 2 = above
***   In run_es_split (not saved): VAR_p, estimate, min95, max95, VAR_c, _cmin95, _cmax95, gap, gap_lb, gap_ub,
***   N, inc_pre_mean (mean income before birth of the persons in the group)
***   Temporary data set $arbeitsdatenpfad/reg_sample_balanced_incsplit.dta is deleted at the end of the file.
********************************************************************************************************************


********************************************************************************************************************
*** 0. Settings
********************************************************************************************************************

*** Splits to run (any of: cut mean med q5 q10)
*global splits cut mean med q5 q10
global splits q10

*** Cut-off for the split "cut" (EUR per year, CPI-adjusted like Finc / Minc): 1 = below, 2 = at or above
global inc_cut 10000

*** Income before birth: "pre1" = income in t-1, "pre12" = mean over t-2 and t-1 (both years required)
global incpre pre1

*** Samples (without prefix DPre / suffix Inc): Labor = employed, Entr = self-employed
global samples Entr


********************************************************************************************************************
*** 1. Income before birth and split groups
********************************************************************************************************************

use Steuerfnr Jahr event_time Finc Minc FAlter MAlter FinData MinData				///
	DPreLaborInc DPreEntrInc DPreLaborInc_M DPreEntrInc_M							///
	using "$arbeitsdatenpfad/reg_sample_balanced.dta", clear

sort Steuerfnr Jahr

*** Own income before birth (one value per person, copied to all years of the household)
foreach sx in F M {
	* (a) Income in t-1 (event_time 9)
	gen temp = `sx'inc if event_time == 9 & `sx'inData == 1
	bys Steuerfnr: egen `sx'inc_pre1 = max(temp)
	drop temp

	* (b) Mean income over t-2 and t-1 (event_time 8 and 9; missing if not observed in both years)
	gen temp = `sx'inc if inlist(event_time, 8, 9) & `sx'inData == 1
	bys Steuerfnr: egen `sx'inc_pre12 = mean(temp)
	bys Steuerfnr: egen temp_n = count(temp)
	replace `sx'inc_pre12 = . if temp_n < 2
	drop temp temp_n

	* Income measure used for the splits (section 0)
	gen `sx'inc_pre = `sx'inc_${incpre}
}

*** Split groups: within sample (employed / self-employed) and within sex, one value per person.
*** Each household has one row per year; event_time == 9 gives exactly one row per person.
foreach sx in F M {
	foreach s of global samples {

		* Sample variable of this sex (women: DPreLaborInc, men: DPreLaborInc_M)
		local smp DPre`s'Inc
		if "`sx'" == "M" local smp DPre`s'Inc_M

		* Persons of this sample with an income before birth (one row per person)
		local person `smp' == 1 & event_time == 9 & `sx'inc_pre != .

		* cut: below / above the fixed amount
		gen `sx'g_`s'_cut = 1 + (`sx'inc_pre >= $inc_cut) if `smp' == 1 & `sx'inc_pre != .

		* mean: below / above the mean of the persons
		qui sum `sx'inc_pre if `person'
		gen `sx'g_`s'_mean = 1 + (`sx'inc_pre >= r(mean)) if `smp' == 1 & `sx'inc_pre != .

		* med, q5, q10: quantile groups of the persons, copied to all years of the household
		foreach nq in 2 5 10 {
			xtile temp = `sx'inc_pre if `person', nquantiles(`nq')
			bys Steuerfnr: egen temp_g = max(temp)
			if `nq' == 2  rename temp_g `sx'g_`s'_med
			if `nq' == 5  rename temp_g `sx'g_`s'_q5
			if `nq' == 10 rename temp_g `sx'g_`s'_q10
			drop temp
		}

		* Overview of the groups (log only; min / max are single values, NOT for release)
		foreach sp of global splits {
			di as result _n "Income before birth by group: `sx', `smp', split `sp'"
			tabstat `sx'inc_pre if `person', by(`sx'g_`s'_`sp') stat(n mean min max) format(%10.0f)
		}
	}
}

*** Save a small data set for the regressions
compress
save "$arbeitsdatenpfad/reg_sample_balanced_incsplit.dta", replace


********************************************************************************************************************
*** 2. Program run_es_split: one regression for one income group and Excel export
********************************************************************************************************************
/*
	Same estimation as run_es in 03_child_penalties.do, for one income group.
	Arguments:
	  var      outcome variable (Finc or Minc)
	  sample   sample-split variable (women: DPreLaborInc / DPreEntrInc, men: ..._M)
	  sex      F = woman (controls for FAlter, keeps FinData == 1), M = man (MAlter, MinData == 1)
	  file     name of the Excel file in $outputpfad
	  grpvar   income group variable (e.g. Fg_Entr_q5)
	  grp      value of the group (e.g. 3); the sheet is called g`grp'
*/

capture program drop run_es_split
program define run_es_split
	args var sample sex file grpvar grp

	use "$arbeitsdatenpfad/reg_sample_balanced_incsplit.dta", clear

	*** Keep observed person and choose the age control
	if "`sex'" == "F" {
		keep if FinData == 1
		local age FAlter
	}
	else {
		keep if MinData == 1
		local age MAlter
	}

	*** Sample split and income group
	keep if `sample' == 1
	keep if `grpvar' == `grp'

	*** Skip if there are no observations (otherwise reg stops the do-file)
	qui count
	if r(N) == 0 {
		di "No observations for `var' in sample `sample', group `grpvar' == `grp': skipped"
		exit
	}

	*** Mean income before birth of the persons in the group (one value per person)
	qui sum `sex'inc_pre if event_time == 9
	local inc_pre_mean = r(mean)

	*** Event-time regression
	reg `var' ib9.event_time* i.`age' i.Jahr, r
	predict `var'_p, xb // linear prediction

	*** Save regression coefficients as variables
	gen estimate = .
	gen min95 = . // stores 95% Confidence Interval
	gen max95 = . // stores 95% Confidence Interval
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

	*** Mean income before birth of the group (same value in all rows)
	gen inc_pre_mean = `inc_pre_mean'

	export excel using "$outputpfad/`file'", sheet(g`grp', replace) firstrow(variables)
end


********************************************************************************************************************
*** 3. Event studies for all splits, groups, samples and both sexes
********************************************************************************************************************
*** One Excel file per sample, sex and split; one sheet per income group (g1 = lowest income)

foreach s of global samples {
	foreach sp of global splits {

		* Number of groups of this split
		local ng = 2
		if "`sp'" == "q5"  local ng = 5
		if "`sp'" == "q10" local ng = 10

		forvalues g = 1/`ng' {
			* Women
			run_es_split Finc DPre`s'Inc   F "incsplit_DPre`s'Inc_F_`sp'" Fg_`s'_`sp' `g'
			* Men
			run_es_split Minc DPre`s'Inc_M M "incsplit_DPre`s'Inc_M_`sp'" Mg_`s'_`sp' `g'
		}
	}
}

cap erase "$arbeitsdatenpfad/reg_sample_balanced_incsplit.dta"

exit
