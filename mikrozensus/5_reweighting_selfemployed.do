********************************************************************************
*** Mikrozensus 2018: reweighting of the self-employed to the employed
********************************************************************************
*** Data:          Mikrozensus 2018, Remote SUF
*** Do-file:       5_reweighting_selfemployed.do (called by 0_master.do)
*** Created:       11 December 2026
*** Last updated:  11 December 2026
*** Author:        Amelie Grosenick
***
*** PURPOSE
***   Same cell reweighting as in the tax data (06a_compute_weights.do): the
***   self-employed (SE) are reweighted to look like the employed (EMPL) in
***   cells of sex x age before the first birth x birth year of the first child
***   x own income quintile x married. Then the balance table shows how the
***   means of other characteristics change: EMPL, SE, SE reweighted.
***
***   Closest possible variables in the Mikrozensus (cross-section 2018):
***     tax data (t-1 = year before first birth)  Mikrozensus
***     EMPL / SE: main income in t-1           ->  employee / self-employed in 2018 (EF117)
***     age in t-1 (agegr)                      ->  age at birth of oldest own child in hh - 1
***     birth year of the first child (byr)     ->  birth year of oldest own child in hh
***     own income quintile in t-1 (incq)       ->  own net income 2018 (EF438), quintile
***                                                 within sex, EMPL and SE pooled
***     married in t-1 (married_cat)            ->  married / registered partnership 2018
***   Missing values get their own category, as in the tax data.
***
***   Sample: employed parents aged 18-64 (employees or self-employed) whose
***   oldest own child in the household is < 18 (so it is likely the first
***   child). Two versions:
***     all:   all first-child birth years
***     coh:   first child born $COH_MIN - $COH_MAX (cohorts of the tax data)
***
***   Weights:
***     w_cell     exactly as in the tax data: unweighted counts, EMPL = 1,
***                SE = (share EMPL in cell) / (share SE in cell), SE weights
***                normalized to mean 1 within sex
***     w_cell_sw  the same with survey-weighted counts (sum of EF952)
***   Balance table: unweighted columns use w_cell, weighted columns use
***   EF952 (EMPL, SE) and EF952 x w_cell_sw (SE reweighted).
***
*** STRUCTURE
***   0) Settings: cohorts, balance variables
***   1) Program rw_balance: balance table
***   2) Program rw_run: sample, cell variables, weights, checks, balance table
***   3) Run: all cohorts and tax-data cohorts
***
*** INPUT DATA:    $data_clean/mz2018_prep.dta (from 1_prep.do)
*** OUTPUT DATA:   none
***
*** OUTPUT FOR RELEASE
***   $exp/mz_5_reweighting.xlsx
***     check_all, check_coh       N EMPL / SE, cells without SE / EMPL, weights,
***                                effective sample size, by gender
***     balance_all, balance_coh   means EMPL, SE, SE reweighted, differences
***                                (unweighted and weighted), N, by gender
***   Check cells with small N.
********************************************************************************


// *****************************************************************************
// 0) settings
// *****************************************************************************

* birth cohorts of the first child in the tax data
global COH_MIN 2003
global COH_MAX 2013

* output file (deleted first so that no old sheets remain)
global file5 "$exp/mz_5_reweighting.xlsx"
capture erase "$file5"

/* balance variables (dummies for categorical variables are created in rw_run):
   matching variables : age_pre by_oldest married inc_net incq_1-incq_5
   demographics       : age east couple german mig_*
   education          : educ_low educ_med educ_high educ_uni
   children           : n_kid_all kid2_hh kid3_hh young_02 young_35 young_614 kita_any
                        n_births birth2 birth3 (women only)
   partner            : sp_none sp_empl sp_se sp_oth sp_noemp p_inc_net p_hours
   work               : hours parttime pt_childcare years_act sec_* */


// *****************************************************************************
// 1) program rw_balance: balance table EMPL / SE / SE reweighted
// *****************************************************************************

/* Columns (by variable and gender 1 male, 2 female, 3 both):
   N_empl, N_se          unweighted number of observations with a valid value
   mean_empl, mean_se    unweighted means
   mean_se_rw            SE mean with w_cell
   diff_raw, diff_rw     SE - EMPL, SE reweighted - EMPL
   closed                1 - diff_rw / diff_raw (share of the gap closed)
   suffix _w             the same, weighted (EF952; SE reweighted EF952 x w_cell_sw) */

capture program drop rw_balance
program define rw_balance
	syntax varlist, FILE(string) SHEET(string)

	preserve

	* stack: 1 EMPL, 2 SE, 3 SE reweighted (copy of the SE)
	expand 2 if target == 0, gen(dup)
	gen rwgroup = 1 if target == 1
	replace rwgroup = 2 if target == 0 & dup == 0
	replace rwgroup = 3 if target == 0 & dup == 1

	* weights per column
	gen wb_u = 1
	replace wb_u = w_cell if rwgroup == 3
	gen wb_w = w_main
	replace wb_w = w_main * w_cell_sw if rwgroup == 3

	* all observations a second time as gender "both"
	expand 2, gen(copy)
	replace gender = 3 if copy == 1

	tempfile base results
	save `base'

	* one block of rows per variable
	local first = 1
	local k = 0
	foreach v of local varlist {
		local k = `k' + 1
		use `base', clear
		keep if !missing(`v') & !missing(wb_u) & !missing(wb_w)
		if _N == 0 continue
		local lab : variable label `v'

		gen one = 1
		gen xu = wb_u * `v'
		gen xw = wb_w * `v'
		collapse (sum) N = one su = wb_u sw = wb_w xu xw, by(gender rwgroup)
		gen m_u = xu / su
		gen m_w = xw / sw
		keep gender rwgroup N m_u m_w
		reshape wide N m_u m_w, i(gender) j(rwgroup)

		* make sure all three columns exist
		foreach c in N1 N2 m_u1 m_u2 m_u3 m_w1 m_w2 m_w3 {
			capture confirm variable `c'
			if _rc != 0 gen `c' = .
		}
		capture drop N3

		rename (N1 N2 m_u1 m_u2 m_u3 m_w1 m_w2 m_w3) ///
			(N_empl N_se mean_empl mean_se mean_se_rw mean_empl_w mean_se_w mean_se_rw_w)

		* differences to EMPL and share of the gap closed by the reweighting
		gen diff_raw = mean_se - mean_empl
		gen diff_rw = mean_se_rw - mean_empl
		gen closed = 1 - diff_rw / diff_raw
		gen diff_raw_w = mean_se_w - mean_empl_w
		gen diff_rw_w = mean_se_rw_w - mean_empl_w
		gen closed_w = 1 - diff_rw_w / diff_raw_w

		gen order = `k'
		gen variable = "`v'"
		gen varlabel = `"`lab'"'
		if `first' == 0 append using `results'
		save `results', replace
		local first = 0
	}

	* show and export
	use `results', clear
	sort order gender
	drop order
	order variable varlabel gender N_empl N_se mean_empl mean_se mean_se_rw diff_raw diff_rw closed ///
		mean_empl_w mean_se_w mean_se_rw_w diff_raw_w diff_rw_w closed_w
	format mean_* diff_* %10.3f
	format closed closed_w %6.3f
	di _n as text "Balance table: `sheet'"
	list variable gender N_empl N_se mean_empl mean_se mean_se_rw closed, sepby(variable) noobs abbreviate(12)

	capture confirm file "`file'"
	if _rc != 0 export excel using "`file'", sheet("`sheet'") firstrow(variables)
	else export excel using "`file'", sheet("`sheet'") sheetreplace firstrow(variables)

	restore
end


// *****************************************************************************
// 2) program rw_run: sample, cells, weights, checks, balance table
// *****************************************************************************

/* Arguments:
   name   suffix of the sheets (all / coh)
   cond   additional sample restriction (e.g. inrange(by_oldest, 2005, 2012)) */

capture program drop rw_run
program define rw_run
	args name cond

	use "$data_clean/mz2018_prep.dta", clear

	* sample: employed parents 18-64 (employees or SE), oldest own child in hh < 18
	keep if sample_emp == 1 & empgroup <= 3 & n_kid_all > 0 & oldest_u18 == 1
	if `"`cond'"' != "" keep if `cond'

	* target: 1 = employed (EMPL), 0 = self-employed (SE, reweighted)
	gen target = (empgroup == 3)
	label define target_lbl 1 "EMPL" 0 "SE", replace
	label values target target_lbl
	tab target gender, m

	// cell variables (as in 06a_compute_weights.do)

	* age before the first birth: age at birth of oldest own child - 1
	gen age_pre = afb_hh - 1
	label variable age_pre "age in year before first birth"
	gen agegr = 9
	replace agegr = 1 if age_pre < 25
	replace agegr = 2 if inrange(age_pre, 25, 29)
	replace agegr = 3 if inrange(age_pre, 30, 34)
	replace agegr = 4 if inrange(age_pre, 35, 39)
	replace agegr = 5 if age_pre >= 40 & age_pre != .
	tab agegr target, m

	* birth year of the first child
	gen byr = by_oldest
	replace byr = 9999 if by_oldest == .
	tab byr target, m

	* own income quintile within sex (EMPL and SE pooled); 0 = missing
	gen incq = .
	forvalues g = 1/2 {
		xtile temp = inc_net if gender == `g', nquantiles(5)
		replace incq = temp if gender == `g'
		drop temp
	}
	replace incq = 0 if incq == .
	tab incq target, m

	* married; 9 = missing
	gen married_cat = 9
	replace married_cat = 0 if married == 0
	replace married_cat = 1 if married == 1
	tab married_cat target, m

	// weights

	* number of EMPL / SE per sex (unweighted and survey-weighted)
	bys gender: egen nE = total(target == 1)
	bys gender: egen nS = total(target == 0)
	bys gender: egen nE_w = total((target == 1) * w_main)
	bys gender: egen nS_w = total((target == 0) * w_main)

	* cells within sex
	egen cell = group(gender agegr byr incq married_cat)
	bys cell: egen nE_c = total(target == 1)
	bys cell: egen nS_c = total(target == 0)
	bys cell: egen nE_c_w = total((target == 1) * w_main)
	bys cell: egen nS_c_w = total((target == 0) * w_main)

	* weight: EMPL = 1, SE = share EMPL in cell / share SE in cell
	gen w_cell = 1 if target == 1
	replace w_cell = (nE_c / nE) / (nS_c / nS) if target == 0
	gen w_cell_sw = 1 if target == 1
	replace w_cell_sw = (nE_c_w / nE_w) / (nS_c_w / nS_w) if target == 0

	* normalize SE weights to mean 1 within sex
	forvalues g = 1/2 {
		quietly summarize w_cell if gender == `g' & target == 0
		replace w_cell = w_cell / r(mean) if gender == `g' & target == 0
		quietly summarize w_cell_sw if gender == `g' & target == 0 [aw = w_main]
		replace w_cell_sw = w_cell_sw / r(mean) if gender == `g' & target == 0
	}

	// checks: cells without SE / EMPL, weights, effective sample size (ESS)

	forvalues g = 1/2 {
		di as result "Check gender `g':"
		count if gender == `g' & target == 1 & nS_c == 0
		count if gender == `g' & target == 0 & nE_c == 0
		summarize w_cell if gender == `g' & target == 0, detail
	}

	preserve
	gen one = 1
	gen empl = (target == 1)
	gen se = (target == 0)
	gen empl_nose = (target == 1 & nS_c == 0)
	gen se_noempl = (target == 0 & nE_c == 0)
	gen w_se = w_cell if target == 0
	gen w2_se = w_cell^2 if target == 0
	collapse (sum) N_empl = empl N_se = se N_empl_cell_noSE = empl_nose N_se_cell_noEMPL = se_noempl ///
		sum_w = w_se sum_w2 = w2_se (max) max_w = w_se (p50) p50_w = w_se, by(gender)
	gen ESS_se = sum_w^2 / sum_w2
	drop sum_w sum_w2
	label values gender gender_lbl
	di _n as text "Checks reweighting: `name'"
	list, noobs abbreviate(14)
	capture confirm file "$file5"
	if _rc != 0 export excel using "$file5", sheet("check_`name'") firstrow(variables)
	else export excel using "$file5", sheet("check_`name'") sheetreplace firstrow(variables)
	restore

	// dummies for categorical variables

	forvalues q = 1/5 {
		gen incq_`q' = (incq == `q') if incq > 0
		label variable incq_`q' "own income quintile `q' (within sex)"
	}
	gen young_02 = (kidgroup == 1)
	gen young_35 = (kidgroup == 2)
	gen young_614 = (kidgroup == 3)
	label variable young_02 "youngest child 0-2"
	label variable young_35 "youngest child 3-5"
	label variable young_614 "youngest child 6-14"
	capture tab migstat, gen(mig_)
	capture confirm variable mig_1
	if _rc != 0 gen mig_1 = .
	capture tab sector, gen(sec_)
	capture confirm variable sec_1
	if _rc != 0 gen sec_1 = .

	// balance table

	rw_balance age_pre by_oldest married inc_net incq_1-incq_5 ///
		age east couple german mig_* ///
		educ_low educ_med educ_high educ_uni ///
		n_kid_all kid2_hh kid3_hh young_02 young_35 young_614 kita_any n_births birth2 birth3 ///
		sp_none sp_empl sp_se sp_oth sp_noemp p_inc_net p_hours ///
		hours parttime pt_childcare years_act sec_*, ///
		file("$file5") sheet("balance_`name'")
end


// *****************************************************************************
// 3) run
// *****************************************************************************

* all first-child birth years
rw_run all

* first child born in the cohorts of the tax data
rw_run coh "inrange(by_oldest, $COH_MIN, $COH_MAX)"
