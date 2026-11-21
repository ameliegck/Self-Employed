********************************************************************************************************************
*** Child Penalties: Who becomes self-employed after the first birth? Prediction and heterogeneity split
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           03e_child_penalties_se_entry.do
*** Created:           3 December 2026
*** Last updated:      9 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Who are the women who become self-employed (SE) after the first birth? Do they switch from (likely)
***   staying employed to SE, or from (likely) not working to SE?
***   (1) Sample: women WITHOUT entrepreneurial income in t-2 and t-1.
***   (2) SE entry: main income entrepreneurial in at least one year t+1 to t+5.
***   (3) Predict, from pre-birth characteristics only, the probability that a woman has wage income in t+3
***       (p_work). The model is estimated only on women who do NOT become SE, and predictions are cross-fitted
***       (5 random folds): no woman's prediction comes from a model estimated on her own data
***       (avoids endogenous stratification bias, Abadie, Chingos & West 2018).
***   (4) Terciles of p_work = heterogeneity groups (low / middle / high predicted attachment to wage work).
***   (5) Descriptives (who becomes SE by tercile and by t-1 status) and event studies by tercile.
***
*** STRUCTURE
***   0) Load data, income dummies (as in 03d), sample (no entrepreneurial income in t-2 and t-1)
***   1) SE entry after birth and prediction target (wage income in t+3)
***   2) Pre-birth predictors (one value per woman)
***   3) One row per woman: categories / quintiles of the predictors
***   4) Program predict_cf: cross-fitted prediction (5 folds), LASSO version commented out
***   5) Main prediction (one seed), prediction quality, terciles
***   6) Robustness: other seeds, stability of the terciles, average over seeds
***   7) Descriptives: who becomes SE (Excel for release)
***   8) Merge groups back to the panel, save
***   9) Program run_es_se and event studies by tercile
***
*** INPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced.dta (from 02c_regsample_variables.do)
***
*** OUTPUT DATA
***   $arbeitsdatenpfad/se_entry_pred.dta              (one row per woman: predictors, p_work, groups)
***   $arbeitsdatenpfad/reg_sample_balanced_seentry.dta (panel + groups + Fanywork; used by run_es_se; temporary,
***                                                     deleted at the end of this file)
***
*** OUTPUT FOR RELEASE
***   YES.
***   $outputpfad/ext_se_descr.xlsx           sheets: by_tercile (share SE entry, N, AUC),
***                                           by_status_tercile (t-1 main income x tercile: share SE entry, N),
***                                           seed_stability (share of women in the same tercile across seeds)
***   $outputpfad/ext_se_rel_gap_<group>.xlsx event studies (coefficients, 95% CI, relative gap, N), sheet per
***                                           outcome; <group> = DSESample (all), D_pgrp1, D_pgrp2, D_pgrp3
***   The log (tab, logit, roctab) is NOT for release.
***
*** NOTES
***   - Commuting distance: Fc87111 (one-way distance in km, as reported) is used, not Fc87041 (km relevant for the
***     commuting allowance).
***   - Commuting distance only exists for women with wage income who claim the allowance: category 0 = no km
***     reported (otherwise exactly the women without wage work would drop out of the prediction).
***   - bl: from the AGS, which exists only from 2012 on and is filled backwards (see 01). Women who moved between
***     Laender before 2012 get the wrong Land in t-1.
***   - Small Laender (e.g. Bremen, Saarland) can predict the outcome perfectly; logit then drops observations and
***     these women get no prediction. Section 5 counts missing p_work. If many: pool small Laender.
***   - Married in t-1 enters through sp_type_pre (0 = single) and Minc_q (0 = single). Both have a category for
***     singles, so logit omits one of them as collinear ("omitted" in the log is fine).
***   - "No wage income" means no taxable wage income: minijobs and Elterngeld are not in the tax data.
***   - Main definition of SE entry: MAIN income entrepreneurial (Fmainentr). Robustness: any entrepreneurial
***     income (SEentry_any, only tabulated). If cells are too small, switch the main definition.
***   - 03e does not need the output of 03d, so it can also run on its own.
***
*** VARIABLES USED (created in earlier do-files or raw data)
***   Variable               Description                                                                Source
***   Steuerfnr              Household ID (tax case)                                                    01_prepare_tpp_2018_Vollerhebung
***   Jahr                   Tax year                                                                   01_prepare_tpp_2018_Vollerhebung
***   event_time             Years relative to birth of 1st child (+10, birth = 10)                     02_sample_restrictions
***   by_child1              Birth year of the 1st child                                                02_sample_restrictions
***   FAlter                 Age woman at end of year                                                   01_prepare_tpp_2018_Vollerhebung
***   FinData                Woman observed in data this year                                           02_sample_restrictions
***   Finc_labor_adj         Gross wage woman, CPI-adjusted                                             01_prepare_tpp_2018_Vollerhebung
***   Finc                   Wage + entrepreneurial income woman, CPI-adjusted                          02_sample_restrictions
***   Minc                   Wage + entrepreneurial income man, CPI-adjusted                            02_sample_restrictions
***   Fmainincome            Main income woman (1 wage, 2 entrepr., 3 capital, 4 none)                  02_sample_restrictions
***   Mmainincome            Main income man (1 wage, 2 (or 21 / 22) entrepr., 3 capital, 4 none)       02_sample_restrictions
***   DMarried_pre1          Married in t-1                                                             02_sample_restrictions 
***   bl                     Federal state (from AGS, filled backwards before 2012)                     01_prepare_tpp_2018_Vollerhebung
***   Fc87111                Commuting allowance: one-way distance km woman                             01_prepare_tpp_2018_Vollerhebung
***   Finc_entr_adj          Entrepreneurial income woman, CPI-adjusted                                 01_prepare_tpp_2018_Vollerhebung
***
*** VARIABLES GENERATED IN THIS FILE
***   Variable               Description
***   Fmainentr              Main income entrepreneurial (woman; as in 03d)
***   Fanyentr, Fanylabor    Any entrepreneurial / wage income (woman; not 0, not missing; as in 03d)
***   Fentr_pre              Any entrepreneurial income in t-2 or t-1
***   DSESample              Sample: no entrepreneurial income in t-2 and t-1
***   SEentry                Main income entrepreneurial in at least one year t+1 to t+5
***   SEentry_any            Any entrepreneurial income in at least one year t+1 to t+5 (robustness)
***   work_t3                Any wage income in t+3 (prediction target)
***   age_birth              Age at first birth
***   Flabinc_pre1/2         Wage income in t-1 / t-2
***   Fmaininc_pre           Main income in t-1 (1 wage, 3 capital, 4 none)
***   Minc_pre1              Spouse's income in t-1
***   sp_type_pre            Spouse in t-1: 0 single, 1 employed, 2 SE, 3 capital, 4 no income
***   bl_pre                 Federal state in t-1
***   Fkm_pre                Commuting distance (one-way km) in t-1
***   Flabinc1_q, Flabinc2_q Quintile of wage income t-1 / t-2 among women with wage income (0 = none)
***   Minc_q                 Quintile of spouse's income t-1 among married (0 = single, 9 = missing)
***   Fkm_q                  Quintile of commuting km t-1 among women with km reported (0 = none)
***   fold, p_work           Fold (1-5) and cross-fitted predicted probability of wage income in t+3 (main seed)
***   fold_s2/s3, p_work_s2/s3  Same for robustness seeds
***   p_work_avg             Mean of p_work over the three seeds
***   p_grp, p_grp_s2, p_grp_s3, p_grp_avg  Terciles (1 low, 3 high predicted attachment)
***   D_pgrp1-3              Dummies for the terciles of p_grp (sample splits for run_es_se)
***   Fanywork               Any wage or entrepreneurial income (woman)
***   In run_es_se (not saved): VAR_p, estimate, min95, max95, VAR_c, _cmin95, _cmax95, gap, gap_lb, gap_ub, N
********************************************************************************************************************


********************************************************************************************************************
*** 0. Load data, sample
********************************************************************************************************************

*** load reg_sample_balanced.dta (03d deletes reg_sample_balanced_extmargin.dta at the end)
use "$arbeitsdatenpfad/reg_sample_balanced.dta", clear

*** 02d_sample_predicted_work.do adds its own p_work (all women, other model) to reg_sample_balanced.dta. This
*** file estimates its own p_work and merges it back in section 8 (merge does not overwrite existing variables).
cap drop p_work

*** Income dummies for the woman, same definitions as in 03d_child_penalties_ext_margin.do
gen Fmainentr = (Fmainincome == 2)									// main income entrepreneurial
gen Fanyentr  = (Finc_entr_adj != 0 & Finc_entr_adj != .)			// any entrepreneurial income
gen Fanylabor = (Finc_labor_adj != 0 & Finc_labor_adj != .)			// any wage income

*** Only years in which the woman is observed
keep if FinData == 1

*** Sample: no entrepreneurial income in t-2 and t-1 (event_time 8 and 9)
bys Steuerfnr: egen Fentr_pre = max(cond(inrange(event_time, 8, 9), Fanyentr, .))
gen DSESample = (Fentr_pre == 0)
keep if DSESample == 1


********************************************************************************************************************
*** 1. SE entry after birth and prediction target
********************************************************************************************************************

*** SE entry: main income entrepreneurial in at least one year t+1 to t+5 (event_time 11 to 15)
bys Steuerfnr: egen SEentry = max(cond(inrange(event_time, 11, 15), Fmainentr, .))

*** Robustness: any entrepreneurial income in at least one year t+1 to t+5
bys Steuerfnr: egen SEentry_any = max(cond(inrange(event_time, 11, 15), Fanyentr, .))

*** Prediction target: any wage income in t+3 (event_time 13, after the parental leave period)
bys Steuerfnr: egen work_t3 = max(cond(event_time == 13, Fanylabor, .))


********************************************************************************************************************
*** 2. Pre-birth predictors (t-1 = event_time 9, t-2 = 8), one value per woman
********************************************************************************************************************

*** Age at first birth (event_time 10)
bys Steuerfnr: egen age_birth = max(cond(event_time == 10, FAlter, .))

*** Own wage income in t-1 and t-2
bys Steuerfnr: egen Flabinc_pre1 = max(cond(event_time == 9, Finc_labor_adj, .))
bys Steuerfnr: egen Flabinc_pre2 = max(cond(event_time == 8, Finc_labor_adj, .))

*** Main income type in t-1 (1 wage, 3 capital, 4 none; 2 excluded by the sample)
bys Steuerfnr: egen Fmaininc_pre = max(cond(event_time == 9, Fmainincome, .))

*** Spouse's income and type of main income in t-1 (only if married in t-1)
bys Steuerfnr: egen Minc_pre1 = max(cond(event_time == 9 & DMarried_pre1 == 1, Minc, .))
bys Steuerfnr: egen Mmaininc_pre = max(cond(event_time == 9 & DMarried_pre1 == 1, Mmainincome, .))

gen sp_type_pre = 0 if DMarried_pre1 == 0									// single in t-1
replace sp_type_pre = 1 if DMarried_pre1 == 1 & Mmaininc_pre == 1			// employed spouse
replace sp_type_pre = 2 if DMarried_pre1 == 1 & inlist(Mmaininc_pre, 2, 21, 22) // self-employed spouse
replace sp_type_pre = 3 if DMarried_pre1 == 1 & Mmaininc_pre == 3			// spouse with capital income
replace sp_type_pre = 4 if DMarried_pre1 == 1 & Mmaininc_pre == 4			// spouse with no income

*** Federal state in t-1
bys Steuerfnr: egen bl_pre = max(cond(event_time == 9, bl, .))

*** Commuting distance in t-1: one-way km for the commuting allowance (see open points: Fc87111 vs Fc87041)
bys Steuerfnr: egen Fkm_pre = max(cond(event_time == 9, Fc87111, .))


********************************************************************************************************************
*** 3. One row per woman: categories / quintiles of the predictors
********************************************************************************************************************

preserve
keep if event_time == 9
keep Steuerfnr SEentry SEentry_any work_t3 age_birth Flabinc_pre1 Flabinc_pre2 Fmaininc_pre	///
	DMarried_pre1 Minc_pre1 sp_type_pre bl_pre Fkm_pre by_child1

*** Wage income t-1 / t-2: quintiles among women with wage income, 0 = no wage income (0 or missing)
xtile Flabinc1_q = Flabinc_pre1 if Flabinc_pre1 > 0 & Flabinc_pre1 < ., nq(5)
replace Flabinc1_q = 0 if Flabinc1_q == .
xtile Flabinc2_q = Flabinc_pre2 if Flabinc_pre2 > 0 & Flabinc_pre2 < ., nq(5)
replace Flabinc2_q = 0 if Flabinc2_q == .

*** Spouse's income t-1: quintiles among married, 0 = single, 9 = married but income missing
xtile Minc_q = Minc_pre1 if DMarried_pre1 == 1 & Minc_pre1 < ., nq(5)
replace Minc_q = 0 if DMarried_pre1 == 0
replace Minc_q = 9 if Minc_q == .

*** Commuting km t-1: quintiles among women with km reported, 0 = no km reported (no wage work / no claim)
xtile Fkm_q = Fkm_pre if Fkm_pre > 0 & Fkm_pre < ., nq(5)
replace Fkm_q = 0 if Fkm_q == .

*** Labels
label define Fkm_q 0 "no commuting km reported"
label values Fkm_q Fkm_q
label define sp_type_pre 0 "single" 1 "employed spouse" 2 "SE spouse" 3 "spouse capital inc." 4 "spouse no income"
label values sp_type_pre sp_type_pre

*** Check: categories of the predictors
tab1 Flabinc1_q Flabinc2_q Fmaininc_pre sp_type_pre Minc_q bl_pre Fkm_q, missing
tab SEentry SEentry_any, missing

*** Prediction model: target and predictors (married in t-1 enters via sp_type_pre / Minc_q, category 0 = single)
global pred_y work_t3
global pred_x i.Flabinc1_q i.Flabinc2_q i.Fmaininc_pre i.sp_type_pre i.Minc_q i.bl_pre i.Fkm_q	///
	c.age_birth##c.age_birth i.by_child1


********************************************************************************************************************
*** 4. Program: cross-fitted prediction with 5 folds
********************************************************************************************************************
/*
	For a given seed: assign each woman randomly to one of 5 folds. For each fold k, estimate the model on the
	women who do NOT become SE in the other 4 folds and predict for all women in fold k. So every woman's
	prediction comes from a model that was not estimated on her own data.

	Arguments:
	  seed     random seed for the fold assignment
	  suffix   suffix for the new variables (empty for the main seed, e.g. _s2 for robustness)
	Creates: fold`suffix', p_work`suffix'
*/

capture program drop predict_cf
program define predict_cf
	args seed suffix

	*** Random folds 1-5 (sorted first, so the assignment is reproducible)
	sort Steuerfnr
	set seed `seed'
	gen fold`suffix' = ceil(5 * runiform())

	*** Cross-fitting: estimate on the other 4 folds (non-entrants only), predict for fold k
	gen p_work`suffix' = .
	forvalues k = 1/5 {
		logit $pred_y $pred_x if fold`suffix' != `k' & SEentry == 0
		predict temp if fold`suffix' == `k', pr

		/* LASSO version (Stata 16+), instead of the two lines above. Penalized logit; the penalty (lambda) is
		   chosen by 5-fold cross-validation INSIDE the 4 training folds, so the outer cross-fitting stays clean.
		   Interactions could be added here, e.g. i.Flabinc1_q#i.sp_type_pre.
		lasso logit $pred_y $pred_x if fold`suffix' != `k' & SEentry == 0, selection(cv, folds(5)) rseed(`seed')
		predict temp if fold`suffix' == `k', pr penalized		// or: postselection (logit on selected variables)
		*/

		replace p_work`suffix' = temp if fold`suffix' == `k'
		drop temp
	}
end


********************************************************************************************************************
*** 5. Main prediction (one seed), prediction quality, terciles
********************************************************************************************************************

predict_cf 20261203 ""

*** Women without prediction (e.g. perfect prediction in small Laender, see open points)
count if p_work == .

*** Prediction quality out of sample: AUC among non-entrants (only they have the outcome without the SE switch)
*** Rough guide: AUC around 0.7 or higher = terciles separate clearly; close to 0.5 = mostly noise
roctab work_t3 p_work if SEentry == 0
local auc = r(area)

*** Terciles of the predicted probability (1 low, 3 high attachment to wage work), dummies for run_es_se
xtile p_grp = p_work, nq(3)
tab p_grp, gen(D_pgrp)


********************************************************************************************************************
*** 6. Robustness: other seeds, stability of the terciles
********************************************************************************************************************

predict_cf 11111 "_s2"
predict_cf 22222 "_s3"

xtile p_grp_s2 = p_work_s2, nq(3)
xtile p_grp_s3 = p_work_s3, nq(3)

*** Tercile assignment across seeds: should be (almost) on the diagonal
tab p_grp p_grp_s2
tab p_grp p_grp_s3

*** Share of women in the same tercile across seeds
gen same_s2 = (p_grp == p_grp_s2) if p_grp < . & p_grp_s2 < .
gen same_s3 = (p_grp == p_grp_s3) if p_grp < . & p_grp_s3 < .
sum same_s2 same_s3

*** If not stable: average p_work over the seeds and use p_grp_avg instead of p_grp (change section 5)
egen p_work_avg = rowmean(p_work p_work_s2 p_work_s3)
xtile p_grp_avg = p_work_avg, nq(3)

*** Save the person data set
compress
save "$arbeitsdatenpfad/se_entry_pred.dta", replace


********************************************************************************************************************
*** 7. Descriptives: who becomes SE (Excel for release)
********************************************************************************************************************

*** Log only: predicted attachment of entrants vs non-entrants, t-1 status of entrants
tabstat p_work, by(SEentry) stat(mean p25 p50 p75 n)
tab p_grp SEentry, row
tab Fmaininc_pre SEentry, row
tab p_grp SEentry_any, row

*** (a) By tercile: share SE entry, number of women, AUC
gen N = 1
collapse (mean) SEentry SEentry_any p_work (sum) N, by(p_grp)
gen auc = `auc'
export excel using "$outputpfad/ext_se_descr.xlsx", sheet(by_tercile, replace) firstrow(variables)

*** (b) By t-1 main income x tercile: share SE entry, number of women
use "$arbeitsdatenpfad/se_entry_pred.dta", clear
gen N = 1
collapse (mean) SEentry SEentry_any (sum) N, by(Fmaininc_pre p_grp)
export excel using "$outputpfad/ext_se_descr.xlsx", sheet(by_status_tercile, replace) firstrow(variables)

*** (c) Stability of the terciles across seeds
use "$arbeitsdatenpfad/se_entry_pred.dta", clear
gen N = 1
collapse (mean) same_s2 same_s3 (sum) N
export excel using "$outputpfad/ext_se_descr.xlsx", sheet(seed_stability, replace) firstrow(variables)

restore


********************************************************************************************************************
*** 8. Merge groups back to the panel, save
********************************************************************************************************************

merge m:1 Steuerfnr using "$arbeitsdatenpfad/se_entry_pred.dta", keepusing(p_work p_grp p_grp_avg D_pgrp1 D_pgrp2 D_pgrp3) nogen

*** Outcome: any work income (wage or entrepreneurial)
gen Fanywork = (Fanylabor == 1 | Fanyentr == 1)
label variable Fanywork "Lohn- oder unternehmerisches Einkommen vorhanden -Frau-"

compress
save "$arbeitsdatenpfad/reg_sample_balanced_seentry.dta", replace


********************************************************************************************************************
*** 9. Event studies by tercile
********************************************************************************************************************
/*
	Copy of run_es from 03d_child_penalties_ext_margin.do, only for women, loading
	reg_sample_balanced_seentry.dta. Same regression: outcome on event-time dummies (t-1 omitted), age and
	calendar year fixed effects; coefficients, 95% CI, counterfactual, relative gap, N to Excel.

	Arguments:
	  var      outcome variable (e.g. Fmainentr)
	  sample   sample-split variable (DSESample, D_pgrp1, D_pgrp2, D_pgrp3), keep if == 1
	  file     name of the Excel file in $outputpfad
*/

capture program drop run_es_se
program define run_es_se
	args var sample file

	use "$arbeitsdatenpfad/reg_sample_balanced_seentry.dta", clear

	*** Sample split
	keep if `sample' == 1

	*** Skip if there are no observations (otherwise reg stops the do-file)
	qui count
	if r(N) == 0 {
		di "No observations for `var' in sample `sample': skipped"
		exit
	}

	*** Event-time regression
	reg `var' ib9.event_time* i.FAlter i.Jahr, r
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

*** Outcomes: SE (main / any), wage income, any work income, earnings
global out_se Fmainentr Fanyentr Fanylabor Fanywork Finc

*** All women of the sample, then each tercile (1 low, 3 high predicted attachment)
foreach s in DSESample D_pgrp1 D_pgrp2 D_pgrp3 {
	foreach o of global out_se {
		run_es_se `o' `s' "ext_se_rel_gap_`s'"
	}
}

*** delete the temporary panel data set (as 03d does with its data set)
cap erase "$arbeitsdatenpfad/reg_sample_balanced_seentry.dta"

exit
