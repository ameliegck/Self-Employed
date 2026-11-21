********************************************************************************************************************
*** Child Penalties: Childcare expansion and child penalties (event study as in Kleven et al. 2024)
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018 + external regional data 2002-2020
*** Do-file:           08_cc_kleven.do
*** Created:           01 December 2026
*** Last updated:      02 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Estimates how the expansion of childcare for children under 3 changes the child penalty, following the
***   replication code of Kleven et al. (2024), 420_childcare.do, and the treatment definition of Duletzki
***   (pooled regression y = treated x e x t + calendar year FE + age FE, coefficients scaled by the
***   counterfactual outcome without children). The further specifications are in 07b_cc_regressions_rollout.do.
***   Starts from cc_regsample.dta (panel p5, built in 07_cc_create_regression_sample.do). No Kreis controls
***   (global cc_kleven_controls is empty).
***
*** STRUCTURE
***   Settings (samples, outcomes, standard errors)
***   1) Program cc_post: posts one scaled coefficient (lincom) to the results file
***   2) Program run_cc: one regression + scaled coefficients + ITT / TOT, export to Excel
***   3) Run the regressions
***
*** INPUT DATA
***   $arbeitsdatenpfad/cc_regsample.dta   (from 07_cc_create_regression_sample.do p5)
***
*** OUTPUT DATA
***   none
***
*** OUTPUT FOR RELEASE
***   YES. $outputpfad/cc_kleven_<sample>.xlsx, one sheet per outcome (Finc, d_FWorks). Columns:
***   group (0 change control, 1 change treated, 2 penalty level control, 5 diff-in-diff), e, t, b, se, lb, ub,
***   N_cell (person-years in the cell), N_obs, number of treated / control Kreise, coverage difference
***   (first stage), ITT and TOT.
***   Second sheet per outcome (<outcome>_pen): child penalties per year after birth (e = -5 ... 10), averaged
***   over t = $cc_tpost_min to $cc_tpost_max: penalty_control, penalty_treated, penalty_change (+ 95% CI),
***   N_control, N_treated (person-years). Penalties are positive numbers (share of the counterfactual);
***   penalty_change > 0 = child penalty increases, < 0 = child penalty decreases after the expansion.
***
*** NOTES
***   - Standard errors clustered at the Kreis level (as in the paper draft); Kleven use robust standard
***     errors. Change the global cc_vce to "robust" for Kleven's version.
***   - Outcomes are Finc and d_FWorks from 02, unchanged (no zeros filled in, unlike Kleven).
********************************************************************************************************************

********************************************************************************************************************
*** Settings
********************************************************************************************************************

*** Treatment definition (threshold, years, placebo years): see 07_cc_create_regression_sample.do

*** Standard errors: clustered at the Kreis (paper draft). Kleven: "robust"
global cc_vce "cluster kreis_id"

*** Samples to run (names of the sample dummies)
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

*** Years after the expansion used for the child penalties per year after birth
*** (sheet <outcome>_pen): average over t = cc_tpost_min to cc_tpost_max
global cc_tpost_min 0
global cc_tpost_max 5

*** Kreis-level controls (empty = Kleven's specification: only age and year FE). Categorical controls as i.<var>.
*** Missing controls drop the observation.
global cc_kleven_controls // e.g. pop cc_rate_36 urban unemployed bip_pc


********************************************************************************************************************
*** 1. Program cc_post: one scaled coefficient (lincom) -> results file
********************************************************************************************************************
/*
	Arguments: postfile handle, group, e, t, then the lincom expression.
	If lincom is not possible (empty cell, omitted coefficient, missing scaling factor) a missing value is
	posted instead of stopping the do-file.
*/

capture program drop cc_post
program define cc_post
	gettoken pf 0 : 0
	gettoken g  0 : 0
	gettoken e  0 : 0
	gettoken t  0 : 0

	capture lincom `0'
	if _rc == 0 {
		post `pf' (`g') (`e') (`t') (r(estimate)) (r(se))
	}
	else {
		post `pf' (`g') (`e') (`t') (.) (.)
	}
end


********************************************************************************************************************
*** 2. Program run_cc: one regression, scaled coefficients, ITT / TOT, export
********************************************************************************************************************
/*
	Arguments:
	  y        outcome (Finc or d_FWorks)
	  sample   sample-split dummy (e.g. DSampleAll, DPreLaborInc)
	  file     name of the Excel file in $outputpfad

	Results (variable group), as in Kleven:
	  0 = change of the child penalty in control Kreise relative to t = -1 (scaled)
	  1 = change of the child penalty in treated Kreise relative to t = -1 (scaled)
	  2 = level of the child penalty in control Kreise (scaled)
	  5 = diff-in-diff: treated minus control change (scaled) -> "Impact on child penalty"
	  At e = -1, groups 0 / 1 are the changes in pre-birth outcomes (Kleven Fig. 9a / 10a).
*/

capture program drop run_cc
program define run_cc
	args y sample file

	use "$arbeitsdatenpfad/cc_regsample.dta", clear
	keep if `sample' == 1
	keep if FinData == 1				// woman observed in this year

	*** First stage: change in coverage, treated vs. control, t = -1 vs. t = 0 to 5 (as in Kleven)
	gen after = (cc_t >= 0)
	reg cc_coverage i.treated##i.after if inrange(cc_t, -1, 5), vce($cc_vce)
	local cov_diff    = _b[1.treated#1.after]
	local cov_diff_se = _se[1.treated#1.after]

	*** Main regression: full interaction treated x e x t, calendar year FE, age FE
	* ib99: e = -1 and t = -1 are the omitted categories
	reg `y' i.treated##ib99.e100##ib99.t100 i.Jahr i.FAlter $cc_kleven_controls, vce($cc_vce)
	keep if e(sample)
	local N_obs = e(N)

	*** Prediction without the event-time terms (Kleven: yhat_c = yhat_u - b)
	* Setting e to the omitted category (99) removes all terms with e (e, e x t, e x treated, e x t x treated)
	* Interpretation: what the mother would have earned (or how likely she would be to work) in that year
	* without a child; used to turn the coefficients from euros into a child penalty in percent.

	gen e100_keep = e100
	replace e100 = 99
	predict yhat_c, xb
	replace e100 = e100_keep
	drop e100_keep

	*** Number of Kreise and person-years per cell (for the output check)
	egen tag = tag(kreis_id)
	qui count if tag == 1 & treated == 1
	local n_kr_t = r(N)
	qui count if tag == 1 & treated == 0
	local n_kr_c = r(N)

	preserve
		gen N_cell = 1
		gen e = cc_e
		gen t = cc_t
		collapse (sum) N_cell, by(treated e t)
		tempfile cells
		save `cells'
	restore

	*** Results file
	tempname pf
	tempfile res
	postfile `pf' group e t b se using `res'

	* t = -1 is the reference year: changes and diff-in-diff are 0 by construction
	forvalues e = -5/10 {
		post `pf' (0) (`e') (-1) (0) (0)
		post `pf' (1) (`e') (-1) (0) (0)
		post `pf' (5) (`e') (-1) (0) (0)
	}

	* e = -1 is the reference event time: penalty level and diff-in-diff are 0 by construction
	forvalues t = -5/10 {
		post `pf' (2) (-1) (`t') (0) (0)
		if `t' != -1 post `pf' (5) (-1) (`t') (0) (0)
	}

	* Level of the child penalty in t = -1 (control), scaled by the counterfactual
	forvalues e = -5/10 {
		if `e' == -1 continue
		local ee = `e' + 100
		qui sum yhat_c if e100 == `ee' & t100 == 99
		if r(N) == 0 continue
		local c = 1/r(mean)
		cc_post `pf' 2 `e' -1 `c'*_b[`ee'.e100]
	}

	* All other cells
	forvalues t = -5/10 {
		if `t' == -1 continue
		local tt = `t' + 100

		forvalues e = -5/10 {
			local ee = `e' + 100

			* Scaling factors: counterfactual mean in the cell (control: all mothers, as in Kleven; treated: treated)
			qui sum yhat_c if e100 == `ee' & t100 == `tt'
			if r(N) == 0 continue			// empty cell: nothing to estimate
			local c = 1/r(mean)
			qui sum yhat_c if e100 == `ee' & t100 == `tt' & treated == 1
			local s = 1/r(mean)				// missing if no treated mothers -> cc_post posts missing

			if `e' == -1 {
				* Pre-birth year: change in outcome relative to t = -1
				cc_post `pf' 0 `e' `t' `c'*_b[`tt'.t100]
				cc_post `pf' 1 `e' `t' `s'*(_b[`tt'.t100] + _b[1.treated#`tt'.t100])
			}
			else {
				* Change of the penalty (control, treated), diff-in-diff, penalty level (control)
				cc_post `pf' 0 `e' `t' `c'*_b[`ee'.e100#`tt'.t100]
				cc_post `pf' 1 `e' `t' `s'*(_b[`ee'.e100#`tt'.t100] + _b[1.treated#`ee'.e100#`tt'.t100])
				cc_post `pf' 5 `e' `t' `s'*_b[1.treated#`ee'.e100#`tt'.t100]
				cc_post `pf' 2 `e' `t' `c'*(_b[`ee'.e100] + _b[`ee'.e100#`tt'.t100])
			}
		}
	}
	postclose `pf'

	*** Prepare the results
	use `res', clear

	* Cell sizes: groups 1 and 5 refer to treated mothers, groups 0 and 2 to control mothers
	gen treated = inlist(group, 1, 5)
	merge m:1 treated e t using `cells', keep(master match) nogen
	drop treated

	gen lb = b - 1.96*se
	gen ub = b + 1.96*se

	*** ITT: average diff-in-diff over e = 0 to 5 and t = 0 to 5
	* As in Kleven: mean of the coefficients, standard error = sqrt(mean of the squared standard errors)
	gen se2 = se^2
	qui sum b if group == 5 & inrange(e, 0, 5) & inrange(t, 0, 5)
	gen itt = r(mean)
	qui sum se2 if group == 5 & inrange(e, 0, 5) & inrange(t, 0, 5)
	gen itt_se = sqrt(r(mean))
	drop se2

	*** TOT: ITT scaled by the first stage (effect of moving coverage from 0 to 100%)
	gen cov_diff    = `cov_diff'
	gen cov_diff_se = `cov_diff_se'
	gen tot    = itt / cov_diff
	gen tot_se = itt_se / cov_diff

	*** Sample information
	gen N_obs           = `N_obs'
	gen n_kreis_treated = `n_kr_t'
	gen n_kreis_control = `n_kr_c'

	label define cc_group 0 "change control" 1 "change treated" 2 "penalty level control" 5 "diff-in-diff", replace
	label values group cc_group

	sort group e t
	export excel using "$outputpfad/`file'", sheet(`y', replace) firstrow(variables)

	*** child penalties per year after birth (e), second sheet "<outcome>_pen"
	* Average over the years after the expansion t = $cc_tpost_min to $cc_tpost_max (as Kleven's averages):
	* mean of the coefficients, standard error = sqrt(mean of the squared standard errors)
	* Penalties are reported as POSITIVE numbers (share of the counterfactual outcome):
	*   penalty = - (scaled event-time effect), e.g. 0.40 = outcome 40% below the counterfactual
	*   penalty_change > 0: child penalty INCREASES in treated Kreise after the expansion
	*   penalty_change < 0: child penalty DECREASES in treated Kreise after the expansion
	keep if inlist(group, 2, 5) & inrange(t, $cc_tpost_min, $cc_tpost_max)
	gen se2 = se^2
	collapse (mean) b se2 (sum) N_cell, by(group e)
	gen se_avg = sqrt(se2)
	drop se2
	reshape wide b se_avg N_cell, i(e) j(group)		// 2 = penalty level control, 5 = diff-in-diff

	* Child penalty in control Kreise
	gen penalty_control    = -b2
	gen penalty_control_lb = -(b2 + 1.96*se_avg2)
	gen penalty_control_ub = -(b2 - 1.96*se_avg2)

	* Change of the child penalty caused by the expansion (diff-in-diff, sign flipped)
	gen penalty_change    = -b5
	gen penalty_change_lb = -(b5 + 1.96*se_avg5)
	gen penalty_change_ub = -(b5 - 1.96*se_avg5)

	* Child penalty in treated Kreise = control penalty + change (CI as in Kleven, Fig. 9d)
	gen penalty_treated    = penalty_control + penalty_change
	gen penalty_treated_lb = penalty_control + penalty_change_lb
	gen penalty_treated_ub = penalty_control + penalty_change_ub

	* Person-years used per year after birth (control / treated)
	rename N_cell2 N_control
	rename N_cell5 N_treated

	keep e penalty_* N_control N_treated
	order e penalty_control* penalty_treated* penalty_change* N_control N_treated
	sort e
	export excel using "$outputpfad/`file'", sheet(`y'_pen, replace) firstrow(variables)
end


********************************************************************************************************************
*** 3. Run the regressions
********************************************************************************************************************

foreach s of global cc_samples {
	foreach y of global cc_outcomes {
		run_cc `y' `s' "cc_kleven_`s'"
	}
}

exit
