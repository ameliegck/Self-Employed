********************************************************************************
* Project:      Child Penalties
* Data:         $cc_regsample.dta (in $arbeitsdatenpfad), set in 07_cc_create_regression_sample.do
* File:         07b_cc_regressions_rollout.do
* Created:      December 2026
* Last updated: 10.12.2026
* Author:       Amelie Grosenick
* Log file:     opened in 00_master.do ($outputpfad/log/child_penalties.log)
*
* Purpose:      Child care rollout and child penalties / entrepreneurship.
*               Runs for the panel chosen in 07_cc_create_regression_sample.do:
*               p5 (balanced 5 years after birth, output in balanced_5) or
*               p4 (balanced 4 years after birth, output in balanced_4).
*               Part 1: raw transition means by event time around first birth
*               Part 2: DiD event study (treated x post x event time), levels and
*                       relative to the counterfactual without children
*               Part 3: treated x birth cohort rel. to expansion (k), by event time
*
* Input:        $arbeitsdatenpfad/$cc_regsample.dta (cc_regsample.dta or cc_regsample_p4.dta)
* Output:       all in $outputpfad_cc (defined in 07_cc_create_regression_sample.do)
*               pdf graphs, transition_mean*.xlsx, reg_levels.xlsx,
*               reg_did_relative.xlsx, reg_relrollout.xlsx
* Output for release: yes (Excel files)
*
* Notes:
*   - Event window set once at the top ($e_from / $e_to for cc_e, $t_from / $t_to
*     for cc_t; default as in Kleven: -5 to 10). Loops, labels, plots and Excel
*     tables only use the event times (and cohorts k) that exist in the data.
*   - Event time -1 (e100 = 99) must exist: it is the reference category.
*
* Variables used: DSampleAll FinData cc_k cc_e cc_t cc_year by_child1 e100 Steuerfnr Jahr
*   d_Fmainentr d_Fanyentr d_Fanyposentr Fmainincome Finc d_FWorks DPreEntrInc
*   treated FAlter kreis_id (all from cc_regsample.dta)
* Variables generated (in memory only): post d_Fturnsentr d_Fturnsentr2-7 temp
*   temp2 insample k100 yhat_c rel_* k_*
********************************************************************************


*********************************************
* Settings
*********************************************

* Window as in Kleven: e and t from -5 to 10 (adjust only here).
* e = event time rel. to first birth (cc_e), t = cc_t.
* If the data contain fewer years, only the existing ones are used.
global e_from = -5
global e_to   = 10
global t_from = -5
global t_to   = 10


*********************************************
* Programs (defined once, used below)
*********************************************

*------------------------------------------------------------------------------
* es_out <name>
* Run directly after: reg y i.treated##i.post##ib99.e100 ...
*   1) saves the regression table to reg_levels.xlsx (sheet <name>)
*   2) coefficient plot treated x post x e in levels -> <name>.pdf
*   3) effects relative to the counterfactual without children
*      -> <name>_rel.pdf and reg_did_relative.xlsx (sheet <name>)
* Only event times in $elevels are used; cells without data are left empty.
*------------------------------------------------------------------------------
cap program drop es_out
program define es_out
	args name

	* 1) Regression table to Excel: replay the last regression (quietly) so that
	*    r(table) surely belongs to it, then store it
	qui regress
	matrix T = r(table)'
	putexcel set "$outputpfad_cc/reg_levels.xlsx", sheet("`name'", replace) modify
	putexcel A1 = matrix(T), names
	putexcel L1 = "N" L2 = `e(N)'

	* 2) Coefficient plot in levels, x-axis labels only for existing event times
	local lab
	foreach ee of global elevels {
		local e = `ee' - 100
		local lab `"`lab' 1.treated#1.post#`ee'.e100 = "`e'""'
	}
	* capture: if nothing can be plotted, the code does not stop
	cap noi coefplot, keep(1*.treated#1*.post#*.e100) vertical omitted baselevels yline(0) ///
		xtitle("Year relative to birth of first child (e)") coeflabels(`lab')
	if _rc == 0 graph export "$outputpfad_cc/`name'.pdf", as(pdf) replace

	* 3) Counterfactual without children (yhat_c): set e to the omitted
	*    category (-1), predict, set e back
	cap drop yhat_c
	gen e100_keep = e100
	replace e100 = 99
	predict yhat_c if e(sample), xb
	replace e100 = e100_keep
	drop e100_keep

	* Empty results variables: one row per event time in the data
	cap drop rel_*
	gen rel_e  = .
	gen rel_b  = .
	gen rel_lb = .
	gen rel_ub = .
	gen rel_N  = .

	local row = 0
	foreach ee of global elevels {
		local e = `ee' - 100
		local row = `row' + 1
		replace rel_e = `e' in `row'

		* Number of observations in the regression sample in this event time
		qui count if e(sample) & e100 == `ee'
		replace rel_N = r(N) in `row'

		* Reference year -1: effect is 0 by construction
		if `e' == -1 {
			replace rel_b  = 0 in `row'
			replace rel_lb = 0 in `row'
			replace rel_ub = 0 in `row'
			continue
		}

		* Scale = 1 / counterfactual mean of treated post mothers in this year
		* (skip if there are no such mothers)
		qui sum yhat_c if treated == 1 & post == 1 & e100 == `ee'
		if r(N) == 0 | r(mean) == 0 continue
		local s = 1/r(mean)

		* Relative effect; skip if the coefficient does not exist or was omitted
		cap lincom `s'*_b[1.treated#1.post#`ee'.e100]
		if _rc continue
		if r(se) == 0 continue
		replace rel_b  = r(estimate) in `row'
		replace rel_lb = r(estimate) - 1.96*r(se) in `row'
		replace rel_ub = r(estimate) + 1.96*r(se) in `row'
	}

	list rel_e rel_b rel_lb rel_ub rel_N if !missing(rel_e), noobs

	* Plot relative effects (x-axis from first to last event time in the data)
	cap noi twoway (rcap rel_lb rel_ub rel_e) (scatter rel_b rel_e), yline(0) xline(-0.5) legend(off) ///
		xtitle("Year relative to birth of first child (e)") xlabel($emin(1)$emax)
	if _rc == 0 graph export "$outputpfad_cc/`name'_rel.pdf", as(pdf) replace

	* Save to Excel: event time, estimate, 95% CI, number of observations
	export excel rel_e rel_b rel_lb rel_ub rel_N using "$outputpfad_cc/reg_did_relative.xlsx" ///
		if !missing(rel_e), sheet("`name'", replace) firstrow(variables)

	drop rel_*
end

*------------------------------------------------------------------------------
* k_out <name>
* Run directly after: reg y i.treated##ib97.k100##ib99.e100 ...
* For every post-birth year e >= 1 in the data:
*   plot treated x k coefficients -> <name>_relrollout_p<e>.pdf
*   save k, estimate, 95% CI -> reg_relrollout.xlsx (sheet <name>_p<e>)
* Only cohorts k in $klevels are used; missing coefficients are left empty.
*------------------------------------------------------------------------------
cap program drop k_out
program define k_out
	args name

	foreach ee of global elevels {
		local e = `ee' - 100
		if `e' < 1 continue		// only years after birth

		* x-axis labels only for existing cohorts k
		local lab
		foreach kk of global klevels {
			local k = `kk' - 100
			local lab `"`lab' 1.treated#`kk'.k100#`ee'.e100 = "`k'""'
		}

		cap noi coefplot, keep(1*.treated#*.k100#`ee'.e100) vertical omitted baselevels yline(0) ///
			xtitle("Birth cohort relative to expansion (k)") coeflabels(`lab')
		if _rc == 0 graph export "$outputpfad_cc/`name'_relrollout_p`e'.pdf", as(pdf) replace

		* Coefficients to Excel, one row per cohort k
		cap drop k_*
		gen k_k  = .
		gen k_b  = .
		gen k_lb = .
		gen k_ub = .

		local row = 0
		foreach kk of global klevels {
			local row = `row' + 1
			replace k_k = `kk' - 100 in `row'
			cap lincom _b[1.treated#`kk'.k100#`ee'.e100]
			if _rc continue		// coefficient does not exist
			replace k_b  = r(estimate) in `row'
			replace k_lb = r(estimate) - 1.96*r(se) in `row'
			replace k_ub = r(estimate) + 1.96*r(se) in `row'
		}

		export excel k_k k_b k_lb k_ub using "$outputpfad_cc/reg_relrollout.xlsx" ///
			if !missing(k_k), sheet("`name'_p`e'", replace) firstrow(variables)
		drop k_*
	}
end


******************************************************************************************
* I pool all the post-expansion periods k together into one post (and also one pre) period
* This allows me to show the effect by years around birth year (different x-axis) and with
* some more power
* I do this in levels and then relative to the value in year before first birth (-1)
******************************************************************************************

* Income and any income dummy for all people
* Income and any income dummy for previous Entrepreneurs
* For all: reporting any main income from self-employment
* For all: reporting any income from self-employment
* For all: having main income entrepreneur
* For all: turning main income entrepreneur (first time)
* For all: turning main income entrepreneur, no previous self-employment income
* For all: turning main income entrepreneur, previous self-employment income (on the side)
* For all: turning any income entrepreneur (first time)


*********************************************
* load data
*********************************************

use "$arbeitsdatenpfad/$cc_regsample.dta", clear

*********************************************
* restrict sample
*********************************************

keep if DSampleAll == 1
keep if FinData == 1				// woman observed in this year

** keep -6 to +8 years around expansion (at least two periods for pre-trends)
keep if inrange(cc_k, -6, 8)

*********************************************
* generate variables
*********************************************

// post is defined as birth after expansion (also partially treated in control group)
// or post also for those that had a child up to two years before (they can now also use Kita)

cap drop post
gen post = (by_child1 >= cc_year - 2) if !missing(cc_year)

// Dummys for turning entrepreneur

	* switch from no or other main income to entrepreneur
	cap drop temp
	sort Steuerfnr
	by Steuerfnr: egen temp = min(Jahr) if d_Fmainentr == 1
	gen d_Fturnsentr = (Jahr == temp)

	* switch from other main income to entrepreneur
	cap drop temp
	by Steuerfnr: egen temp = min(Jahr) if d_Fmainentr == 1
	gen d_Fturnsentr2 = (Jahr == temp)
	sort Steuerfnr Jahr
	by Steuerfnr: replace d_Fturnsentr2 = 0 if Fmainincome[_n-1] == 4

	* switch from no income to entrepreneur
	cap drop temp
	by Steuerfnr: egen temp = min(Jahr) if d_Fmainentr == 1
	gen d_Fturnsentr3 = (Jahr == temp)
	sort Steuerfnr Jahr
	by Steuerfnr: replace d_Fturnsentr3 = 0 if Fmainincome[_n-1] != 4

	* first time any entrepreneur income
	cap drop temp
	by Steuerfnr: egen temp = min(Jahr) if d_Fanyentr == 1
	gen d_Fturnsentr4 = (Jahr == temp)
	sort Steuerfnr Jahr

	* first time any positive entrepreneur income
	cap drop temp
	by Steuerfnr: egen temp = min(Jahr) if d_Fanyposentr == 1
	gen d_Fturnsentr5 = (Jahr == temp)
	sort Steuerfnr Jahr

	* first time main entrepreneur income but had some entr income one side before
	* drop helper variables with a wildcard ("cap drop temp temp2" drops nothing if temp2 does not exist)
	cap drop temp*
	by Steuerfnr: egen temp = min(Jahr) if d_Fmainentr == 1
	by Steuerfnr: egen temp2 = min(Jahr) if d_Fanyentr == 1
	gen d_Fturnsentr6 = (Jahr == temp)
	replace d_Fturnsentr6 = 0 if temp2 >= temp

	* first time main entrepreneur income but had no entr income one side before
	cap drop temp*
	by Steuerfnr: egen temp = min(Jahr) if d_Fmainentr == 1
	by Steuerfnr: egen temp2 = min(Jahr) if d_Fanyentr == 1
	gen d_Fturnsentr7 = (Jahr == temp)
	replace d_Fturnsentr7 = 0 if temp2 < temp
	drop temp*

	* Check that all dummies exist, so the code stops here and not after the first
	* regressions if one is missing
	confirm variable d_Fturnsentr d_Fturnsentr2 d_Fturnsentr3 d_Fturnsentr4 d_Fturnsentr5 d_Fturnsentr6 d_Fturnsentr7

* Cohort relative to expansion (k), shifted by 100 for factor variables
cap drop k100
gen k100 = cc_k + 100


*********************************************
* Event window
*********************************************

* Restrict to the wanted event window. Done after the dummies above, so the
* definition of "first time" is not changed by the window.
keep if inrange(cc_e, $e_from, $e_to) & inrange(cc_t, $t_from, $t_to)

* Event times that really exist in the data (e.g. 98 99 100 ... 103)
levelsof e100, local(elevels)
global elevels `elevels'

* First and last event time in the data (for the x-axis of the plots)
sum e100, meanonly
global emin = r(min) - 100
global emax = r(max) - 100

* Cohorts k that really exist in the data
levelsof k100, local(klevels)
global klevels `klevels'

di "Event times in the data: $emin to $emax"

* Value labels for e100 (only for existing event times)
cap label drop elab
foreach ee of global elevels {
	label define elab `ee' "`=`ee'-100'", add
}
label values e100 elab


******************************************************************************************
* Plot the baseline of becoming entrepreneur over sample by event time rel. to first birth
******************************************************************************************

local dummys d_Fturnsentr d_Fturnsentr2 d_Fturnsentr3 d_Fturnsentr4 d_Fturnsentr5 d_Fturnsentr6 d_Fturnsentr7 d_FWorks

foreach d of local dummys {

	// RAW MEAN

	reg `d' i.e100, vce(cluster kreis_id)
	cap drop insample
	gen insample = e(sample)
	margins e100, saving("$arbeitsdatenpfad/temp", replace)
	marginsplot, recast(scatter) recastci(rcap) xline(99.5, lpattern(dash))
	graph export "$outputpfad_cc/transition_mean_`d'.pdf", as(pdf) replace

	// Save as Excel

	preserve
		keep if insample
		contract e100, freq(N)
		rename e100 _m1
		merge 1:1 _m1 using "$arbeitsdatenpfad/temp", nogen keepusing(_margin _ci_lb _ci_ub)
		gen e = _m1 - 100
		rename (_margin _ci_lb _ci_ub) (mean lb ub)
		export excel e N mean lb ub using "$outputpfad_cc/transition_mean.xlsx", sheet("`d'", replace) firstrow(variables)
	restore


	// MEAN CONTROLLING FOR AGE AND CALENDAR YEAR

	reg `d' i.e100 i.FAlter i.Jahr, vce(cluster kreis_id)
	cap drop insample
	gen insample = e(sample)
	margins e100, saving("$arbeitsdatenpfad/temp", replace)
	marginsplot, recast(scatter) recastci(rcap) xline(99.5, lpattern(dash))
	graph export "$outputpfad_cc/transition_mean_controls_`d'.pdf", as(pdf) replace

	// Save as Excel

	preserve
		keep if insample
		contract e100, freq(N)
		rename e100 _m1
		merge 1:1 _m1 using "$arbeitsdatenpfad/temp", nogen keepusing(_margin _ci_lb _ci_ub)
		gen e = _m1 - 100
		rename (_margin _ci_lb _ci_ub) (mean lb ub)
		export excel e N mean lb ub using "$outputpfad_cc/transition_mean_controls.xlsx", sheet("`d'", replace) firstrow(variables)
	restore


	// MEAN CONTROLLING FOR AGE AND CALENDAR YEAR AND BEING TREATED

	reg `d' i.e100 i.treated i.FAlter i.Jahr, vce(cluster kreis_id)
	cap drop insample
	gen insample = e(sample)
	margins e100, saving("$arbeitsdatenpfad/temp", replace)
	marginsplot, recast(scatter) recastci(rcap) xline(99.5, lpattern(dash))
	graph export "$outputpfad_cc/transition_mean_controls_treated_`d'.pdf", as(pdf) replace

	// Save as Excel

	preserve
		keep if insample
		contract e100, freq(N)
		rename e100 _m1
		merge 1:1 _m1 using "$arbeitsdatenpfad/temp", nogen keepusing(_margin _ci_lb _ci_ub)
		gen e = _m1 - 100
		rename (_margin _ci_lb _ci_ub) (mean lb ub)
		export excel e N mean lb ub using "$outputpfad_cc/transition_mean_controls_treated.xlsx", sheet("`d'", replace) firstrow(variables)
	restore

}



*********************************************
* Regressions
*********************************************
global cc_controls ""

* global cc_controls sh_fem_acad bip_pc debt bev_w2040 sh_cdu sh_fem_2040 pop urban in_gem_1850 out_gem_1850 in_kr_1850 out_kr_1850

* After each regression, es_out saves the table, the plot in levels and the
* relative effects (plot + Excel) for all event times in the data.


* Income and any income dummy for all people
*********************************************

// INCOME
reg Finc i.treated##i.post##ib99.e100 i.Jahr i.FAlter i.kreis_id $cc_controls, vce(cluster kreis_id)
estimates store did
es_out finc_dsampleall

// EMPLOYMENT DUMMY
reg d_FWorks i.treated##i.post##ib99.e100 i.Jahr i.FAlter i.kreis_id $cc_controls, vce(cluster kreis_id)
es_out fworks_dsampleall


* Income and any income dummy for entrepreneurs
*********************************************

// INCOME
reg Finc i.treated##i.post##ib99.e100 i.Jahr i.FAlter i.kreis_id $cc_controls if DPreEntrInc == 1, vce(cluster kreis_id)
es_out finc_dpreentrinc

// EMPLOYMENT DUMMY
reg d_FWorks i.treated##i.post##ib99.e100 i.Jahr i.FAlter i.kreis_id $cc_controls if DPreEntrInc == 1, vce(cluster kreis_id)
es_out fworks_dpreentrinc

// MAIN INCOME ENTREPRENEUR	(= STAYS SELF EMPLOYED)
reg d_Fmainentr i.treated##i.post##ib99.e100 i.Jahr i.FAlter i.kreis_id $cc_controls if DPreEntrInc == 1, vce(cluster kreis_id)
es_out mainentr_dpreentrinc


* For all: reporting any main income from self-employment
*********************************************
reg d_Fmainentr i.treated##i.post##ib99.e100 i.Jahr i.FAlter i.kreis_id $cc_controls, vce(cluster kreis_id)
es_out mainentr_dsampleall


* For all: reporting any income from self-employment
*********************************************
reg d_Fanyentr i.treated##i.post##ib99.e100 i.Jahr i.FAlter i.kreis_id $cc_controls, vce(cluster kreis_id)
es_out anyentr_dsampleall


* For all: turning main income entrepreneur (first time)
*********************************************
reg d_Fturnsentr i.treated##i.post##ib99.e100 i.Jahr i.FAlter i.kreis_id $cc_controls, vce(cluster kreis_id)
es_out turnsentr_dsampleall


* For all: turning main income entrepreneur, no previous self-employment income
*********************************************
reg d_Fturnsentr7 i.treated##i.post##ib99.e100 i.Jahr i.FAlter i.kreis_id $cc_controls, vce(cluster kreis_id)
es_out turnsentr_notbefore_dsampleall


* For all: turning main income entrepreneur, some previous self-employment income
*********************************************
reg d_Fturnsentr6 i.treated##i.post##ib99.e100 i.Jahr i.FAlter i.kreis_id $cc_controls, vce(cluster kreis_id)
es_out turnsentr_somebefore_dsampleall




******************************************************************************************
* I look at women in the same year after birth and see if their response differs by
* when the child care was rolled out in their county. This is implemented by
* replacing post with cohort dummys after expansion and look at one child age at a times
* this shows that child penalties were not already on yearly trends and by averaging
* post and pre cohorts together I just get this general time trends
******************************************************************************************

* k_out plots and saves the k coefficients for every post-birth year in the data

* omit birth cohort -3 (like post birth year >= expansion year - 2)
reg d_Fturnsentr i.treated##ib97.k100##ib99.e100 i.Jahr i.kreis_id i.FAlter, vce(cluster kreis_id)
k_out turnsentr

* omit birth cohort -3 (like post birth year >= expansion year - 2)
reg d_Fturnsentr6 i.treated##ib97.k100##ib99.e100 i.Jahr i.kreis_id i.FAlter, vce(cluster kreis_id)
k_out turnsentr_somebefore

* omit birth cohort -3 (like post birth year >= expansion year - 2)
reg d_Fturnsentr7 i.treated##ib97.k100##ib99.e100 i.Jahr i.kreis_id i.FAlter, vce(cluster kreis_id)
k_out turnsentr_notbefore
