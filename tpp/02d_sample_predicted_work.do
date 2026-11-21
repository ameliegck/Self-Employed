********************************************************************************************************************
*** Child Penalties: Sample indicators - predicted to work / not to work after the first birth
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           02d_sample_predicted_work.do
*** Created:           3 December 2026
*** Last updated:      9 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   For ALL women: predict the probability of working after the first birth (any wage or entrepreneurial
***   income in t+3) from pre-birth characteristics only, and create two sample indicators:
***     DLikelyWork   = 1 if the predicted probability is above the median
***     DLikelyNoWork = 1 if it is at or below the median
***   Two versions: (a) logit (main, always run) and (b) LASSO logit (commented out, can be switched on; own
***   variables with suffix _lasso). Predictions are cross-fitted with 5 random folds: each woman's prediction comes from a
***   model estimated on the other 4 folds, never on her own data (Abadie, Chingos & West 2018).
***   The indicators are added to reg_sample_balanced.dta, so every do-file can split the sample with them
***   (e.g. keep if DLikelyWork == 1).
***
*** STRUCTURE
***   0) Load data, prediction target (work in t+3)
***   1) Pre-birth predictors (one value per woman)
***   2) One row per woman: categories / quintiles of the predictors
***   3) Program predict_cf: cross-fitted prediction (5 folds), method logit or lasso
***   4) Prediction, prediction quality, sample indicators: (a) logit, (b) LASSO (commented out)
***   5) Robustness: other seeds (log only)
***   6) Add the indicators to reg_sample_balanced.dta
***
*** INPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced.dta (from 02c_regsample_variables.do)
***
*** OUTPUT DATA
***   $arbeitsdatenpfad/predicted_work.dta      (one row per woman: predictors, p_work, indicators)
***   $arbeitsdatenpfad/reg_sample_balanced.dta (overwritten: + p_work, DLikelyWork, DLikelyNoWork; with LASSO
***                                              also p_work_lasso, DLikelyWork_lasso, DLikelyNoWork_lasso)
***
*** OUTPUT FOR RELEASE
***   NO. Sample creation only. The log (tab, logit, roctab) is not for release.
***
*** NOTES
***   - Work in t+3 = any wage or entrepreneurial income. For wage work only, use Fanylabor in section 0.
***   - Own income in t-1 / t-2: wage income. Women with only entrepreneurial income are in
***     category 0 there and are distinguished by the main income type in t-1 (Fmaininc_pre).
***   - Commuting distance: Fc87111 (one-way km as reported) is used, not Fc87041 (km relevant for the allowance).
***   - Commuting km only exist for women with wage income who claim the allowance: category 0 = no km reported.
***   - bl: from the AGS (only from 2012 on, filled backwards, see 01). Moves before 2012 are not captured.
***   - Small Laender can predict perfectly; logit then drops them and these women get no prediction (section 4
***     counts missing p_work). If many: pool small Laender.
***   - Married in t-1 enters via sp_type_pre and Minc_q (both 0 = single); logit omits one as collinear.
***   - Minijobs and Elterngeld are not in the tax data: "not working" = no taxable wage / entrepreneurial income.
***   - LASSO needs Stata 16 or newer. It can take long (5 outer folds x 5 inner CV folds); if too
***     slow, use selection(plugin) instead of selection(cv, folds(5)).
***   - Cut-off: median of p_work. For a three-way split use xtile p_work, nq(3) in section 4 instead.
***   - Re-running: the variables are dropped from reg_sample_balanced.dta before they are added again.
***
*** VARIABLES USED (created in earlier do-files or raw data)
***   Variable               Description                                                                Source
***   Steuerfnr              Household ID (tax case)                                                    01_prepare_tpp_2018_Vollerhebung
***   event_time             Years relative to birth of 1st child (+10, birth = 10)                     02_sample_restrictions
***   by_child1              Birth year of the 1st child                                                02_sample_restrictions
***   FAlter                 Age woman at end of year                                                   01_prepare_tpp_2018_Vollerhebung
***   FinData                Woman observed in data this year                                           02_sample_restrictions
***   Finc_labor_adj         Gross wage woman, CPI-adjusted                                             01_prepare_tpp_2018_Vollerhebung
***   Finc_entr_adj          Entrepreneurial income woman, CPI-adjusted                                 01_prepare_tpp_2018_Vollerhebung
***   Minc                   Wage + entrepreneurial income man, CPI-adjusted                            02_sample_restrictions
***   Fmainincome            Main income woman (1 wage, 2 entrepr., 3 capital, 4 none)                  02_sample_restrictions
***   Mmainincome            Main income man (1 wage, 2 (or 21 / 22) entrepr., 3 capital, 4 none)       02_sample_restrictions
***   DMarried_pre1          Married in t-1                                                             02_sample_restrictions 
***   bl                     Federal state (from AGS, filled backwards before 2012)                     01_prepare_tpp_2018_Vollerhebung
***   Fc87111                Commuting allowance: one-way distance km woman                             01_prepare_tpp_2018_Vollerhebung
***
*** VARIABLES GENERATED (saved in reg_sample_balanced.dta: p_work, DLikelyWork, DLikelyNoWork; all others
*** only in predicted_work.dta)
***   Variable               Description
***   p_work                 Cross-fitted predicted probability of working (wage or entr. income) in t+3
***   DLikelyWork            Sample: predicted to work after birth (p_work above the median)
***   DLikelyNoWork          Sample: predicted not to work after birth (p_work at or below the median)
***   p_work_lasso, DLikelyWork_lasso, DLikelyNoWork_lasso   Same with LASSO (only if section 4b is run)
***   same_lasso             Same group with logit and LASSO (log only)
***   work_t3                Any wage or entrepreneurial income in t+3 (prediction target)
***   age_birth              Age at first birth
***   Flabinc1_q, Flabinc2_q Quintile of wage income t-1 / t-2 among women with wage income (0 = none)
***   Fmaininc_pre           Main income in t-1 (1 wage, 2 entrepreneurial, 3 capital, 4 none)
***   sp_type_pre            Spouse in t-1: 0 single, 1 employed, 2 self-employed, 3 capital, 4 no income
***   Minc_q                 Quintile of spouse's income t-1 among married (0 = single, 9 = missing)
***   bl_pre                 Federal state in t-1
***   Fkm_q                  Quintile of commuting km t-1 among women with km reported (0 = none)
***   fold, p_work_s2/s3     Fold of the main seed; predictions with robustness seeds
********************************************************************************************************************


********************************************************************************************************************
*** 0. Load data, prediction target
********************************************************************************************************************

use "$arbeitsdatenpfad/reg_sample_balanced.dta", clear

*** Only years in which the woman is observed
keep if FinData == 1

*** Working = any wage or entrepreneurial income (not 0, not missing)
gen Fwork = (Finc_labor_adj != 0 & Finc_labor_adj != .) | (Finc_entr_adj != 0 & Finc_entr_adj != .)

*** Prediction target: working in t+3 (event_time 13, after the parental leave period)
bys Steuerfnr: egen work_t3 = max(cond(event_time == 13, Fwork, .))


********************************************************************************************************************
*** 1. Pre-birth predictors (t-1 = event_time 9, t-2 = 8), one value per woman
********************************************************************************************************************

*** Age at first birth (event_time 10)
bys Steuerfnr: egen age_birth = max(cond(event_time == 10, FAlter, .))

*** Own wage income in t-1 and t-2
bys Steuerfnr: egen Flabinc_pre1 = max(cond(event_time == 9, Finc_labor_adj, .))
bys Steuerfnr: egen Flabinc_pre2 = max(cond(event_time == 8, Finc_labor_adj, .))

*** Main income type in t-1 (1 wage, 2 entrepreneurial, 3 capital, 4 none)
bys Steuerfnr: egen Fmaininc_pre = max(cond(event_time == 9, Fmainincome, .))

*** Spouse's income and type of main income in t-1 (only if married in t-1)
bys Steuerfnr: egen Minc_pre1 = max(cond(event_time == 9 & DMarried_pre1 == 1, Minc, .))
bys Steuerfnr: egen Mmaininc_pre = max(cond(event_time == 9 & DMarried_pre1 == 1, Mmainincome, .))

gen sp_type_pre = 0 if DMarried_pre1 == 0										// single in t-1
replace sp_type_pre = 1 if DMarried_pre1 == 1 & Mmaininc_pre == 1				// employed spouse
replace sp_type_pre = 2 if DMarried_pre1 == 1 & inlist(Mmaininc_pre, 2, 21, 22)	// self-employed spouse
replace sp_type_pre = 3 if DMarried_pre1 == 1 & Mmaininc_pre == 3				// spouse with capital income
replace sp_type_pre = 4 if DMarried_pre1 == 1 & Mmaininc_pre == 4				// spouse with no income

*** Federal state in t-1
bys Steuerfnr: egen bl_pre = max(cond(event_time == 9, bl, .))

*** Commuting distance in t-1: one-way km for the commuting allowance (see open points)
bys Steuerfnr: egen Fkm_pre = max(cond(event_time == 9, Fc87111, .))


********************************************************************************************************************
*** 2. One row per woman: categories / quintiles of the predictors
********************************************************************************************************************

keep if event_time == 9
keep Steuerfnr work_t3 age_birth Flabinc_pre1 Flabinc_pre2 Fmaininc_pre	///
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

*** Check: categories of the predictors and the target (log only)
tab1 Flabinc1_q Flabinc2_q Fmaininc_pre sp_type_pre Minc_q bl_pre Fkm_q work_t3, missing

*** Prediction model: target and predictors (married in t-1 enters via sp_type_pre / Minc_q, 0 = single)
global pred_y work_t3
global pred_x i.Flabinc1_q i.Flabinc2_q i.Fmaininc_pre i.sp_type_pre i.Minc_q i.bl_pre i.Fkm_q	///
	c.age_birth##c.age_birth i.by_child1


********************************************************************************************************************
*** 3. Program: cross-fitted prediction with 5 folds
********************************************************************************************************************
/*
	For a given seed: assign each woman randomly to one of 5 folds. For each fold k, estimate the model on the
	women in the other 4 folds and predict for all women in fold k.

	Arguments:
	  seed     random seed for the fold assignment
	  suffix   suffix for the new variables (empty for the main logit, e.g. _s2 for robustness, _lasso)
	  method   logit (default) or lasso
	             logit: standard logit with all predictors
	             lasso: penalized logit (Stata 16+); the penalty (lambda) is chosen by 5-fold cross-validation
	                    INSIDE the 4 training folds, so the outer cross-fitting stays clean
	Creates: fold`suffix', p_work`suffix'
*/

capture program drop predict_cf
program define predict_cf
	args seed suffix method

	*** Random folds 1-5 (sorted first, so the assignment is reproducible)
	sort Steuerfnr
	set seed `seed'
	gen fold`suffix' = ceil(5 * runiform())

	*** Cross-fitting: estimate on the other 4 folds, predict for fold k
	gen p_work`suffix' = .
	forvalues k = 1/5 {
		if "`method'" == "lasso" {
			lasso logit $pred_y $pred_x if fold`suffix' != `k', selection(cv, folds(5)) rseed(`seed')
			predict temp if fold`suffix' == `k', pr penalized	// or: postselection (logit on selected variables)
		}
		else {
			logit $pred_y $pred_x if fold`suffix' != `k'
			predict temp if fold`suffix' == `k', pr
		}
		replace p_work`suffix' = temp if fold`suffix' == `k'
		drop temp
	}
end


********************************************************************************************************************
*** 4. Prediction (main seed), prediction quality, sample indicators
********************************************************************************************************************

*** (a) LOGIT (main version)
predict_cf 20261203 "" logit

*** Women without prediction (e.g. perfect prediction in small Laender, see open points)
count if p_work == .

*** Prediction quality out of sample (log only)
*** Rough guide: AUC around 0.7 or higher = groups separate clearly; close to 0.5 = mostly noise
roctab work_t3 p_work

*** Sample indicators: above / at or below the median of p_work
sum p_work, detail
gen DLikelyWork   = (p_work >  r(p50)) if p_work < .
gen DLikelyNoWork = (p_work <= r(p50)) if p_work < .

label variable p_work        "Vorhergesagte Wahrscheinlichkeit Erwerbstaetigkeit in t+3 -Frau-"
label variable DLikelyWork   "Stichprobe: Arbeit nach Geburt wahrscheinlich -Frau-"
label variable DLikelyNoWork "Stichprobe: Arbeit nach Geburt unwahrscheinlich -Frau-"

*** Check: actual work in t+3 by group (log only)
tab DLikelyWork work_t3, row

*** (b) LASSO (alternative version, own variables with suffix _lasso). To try it: remove /* and */ here and in
*** section 6. Same folds as the logit (same seed), so both versions can be compared woman by woman.
/*
predict_cf 20261203 "_lasso" lasso

count if p_work_lasso == .
roctab work_t3 p_work_lasso

sum p_work_lasso, detail
gen DLikelyWork_lasso   = (p_work_lasso >  r(p50)) if p_work_lasso < .
gen DLikelyNoWork_lasso = (p_work_lasso <= r(p50)) if p_work_lasso < .

label variable p_work_lasso        "Vorhergesagte Wahrscheinlichkeit Erwerbstaetigkeit in t+3 (LASSO) -Frau-"
label variable DLikelyWork_lasso   "Stichprobe: Arbeit nach Geburt wahrscheinlich (LASSO) -Frau-"
label variable DLikelyNoWork_lasso "Stichprobe: Arbeit nach Geburt unwahrscheinlich (LASSO) -Frau-"

*** Comparison with the logit: share of women in the same group, AUC of both
gen same_lasso = (DLikelyWork_lasso == DLikelyWork) if DLikelyWork_lasso < . & DLikelyWork < .
sum same_lasso
tab DLikelyWork DLikelyWork_lasso
roccomp work_t3 p_work p_work_lasso
*/


********************************************************************************************************************
*** 5. Robustness: other seeds (log only)
********************************************************************************************************************

predict_cf 11111 "_s2" logit
predict_cf 22222 "_s3" logit

*** Share of women in the same group with another seed: should be close to 1
sum p_work_s2, detail
gen same_s2 = ((p_work_s2 > r(p50)) == DLikelyWork) if p_work_s2 < . & DLikelyWork < .
sum p_work_s3, detail
gen same_s3 = ((p_work_s3 > r(p50)) == DLikelyWork) if p_work_s3 < . & DLikelyWork < .
sum same_s2 same_s3

*** Save the person data set
compress
save "$arbeitsdatenpfad/predicted_work.dta", replace


********************************************************************************************************************
*** 6. Add the indicators to reg_sample_balanced.dta
********************************************************************************************************************

use "$arbeitsdatenpfad/reg_sample_balanced.dta", clear

*** Drop existing versions (when the file is run again)
cap drop p_work DLikelyWork DLikelyNoWork
cap drop p_work_lasso DLikelyWork_lasso DLikelyNoWork_lasso

*** Merge (one value per woman = household): logit version
merge m:1 Steuerfnr using "$arbeitsdatenpfad/predicted_work.dta", keepusing(p_work DLikelyWork DLikelyNoWork) nogen

*** LASSO version (only if section 4b was run: remove /* and */)
/*
merge m:1 Steuerfnr using "$arbeitsdatenpfad/predicted_work.dta", keepusing(p_work_lasso DLikelyWork_lasso DLikelyNoWork_lasso) nogen
*/

compress
save "$arbeitsdatenpfad/reg_sample_balanced.dta", replace

exit
