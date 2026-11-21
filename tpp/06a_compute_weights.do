********************************************************************************************************************
*** Child Penalties: Matching variables and cell weights for the reweighting (self-employed -> employed)
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           06a_compute_weights.do
*** Created:           25 November 2026
*** Last updated:      07 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Creates all variables that are used to reweight the self-employed (SE) so that they look like the employed
***   (EMPL), separately for women and men, and saves them as a PERSON data set (one row per person).
***   Steps:
***     (1) On the household panel (household ID Steuerfnr; woman = prefix F, man = prefix M in the same row), the
***         variables are created for the woman and the man. All are measured BEFORE the first birth (mainly t-1)
***         and are constant within the household, so that one weight per person can be computed later.
***     (2) Personal IDs: woman pid = Steuerfnr * 10 + 1, man pid = Steuerfnr * 10 + 2.
***         In the TPP a man keeps his Steuerfnr and a woman is added to his household when they marry; a single
***         woman has her own household. So each household has at most one woman and one man, and household x
***         sex identifies one person. The sex (and not the position A / B) is used, because 01 has already
***         assigned all variables to the woman (F) and the man (M) in every year.
***     (3) One row per person with only this person's variables, under common names (sex in variable sex).
***         Only persons who are employed or self-employed in t-1 are kept (the reweighting sample).
***     (4) Cell weights: cells = sex x age group in t-1 x birth year of the first child x own income quintile x
***         married in t-1 ($cellvars). Employed (target) get weight 1, self-employed get
***         (share of employed in the cell) / (share of self-employed in the cell), normalised to mean 1 within sex.
***     (5) The weights are merged back to the household panel (women via pid_F, men via pid_M) and a small panel
***         with the variables needed for 06b_child_penalties_reweighted.do is saved.
***
*** STRUCTURE
***   0) Load the household panel (only the variables needed)
***   1) Groups (employed / self-employed in t-1)
***   2) Age in t-1, age at first birth, birth year of the first child
***   3) Own income: (a) in t-1, (b) mean over t-2 and t-1
***   4) Region in t-1 (federal state, West)
***   5) Number of children
***   6) Marital status in t-1
***   7) Spouse: income and type of main income in t-1
***   8) One row per household, personal IDs, one row per person (women and men stacked)
***   9) Income quintiles within sex, labels, overview (log)
***   10) Cell variables (target, age groups, birth year, income quintile, region, spouse type)
***   11) Reweighting: cell weights within sex, checks (log), save weights for women and men
***   12) Merge the weights to the household panel, save reg_sample_balanced_rw.dta
***
*** INPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced.dta (from 02c_regsample_variables.do)
***
*** OUTPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced_rw.dta (household panel with the weight w_cell; used and deleted in
***   06b_child_penalties_reweighted.do)
***   Temporary (deleted at the end): $arbeitsdatenpfad/matching_weights_cell_F.dta, matching_weights_cell_M.dta
***
*** OUTPUT FOR RELEASE
***   NO. Data preparation only. The log contains frequency tables (tab, tabstat) and weight checks (count, sum,
***   effective sample size), not for release.
***
*** VARIABLES USED (created in earlier do-files)
***   Variable               Description                                                                Source
***   Steuerfnr              Household ID (tax case)                                                    01_prepare_tpp_2018_Vollerhebung
***   Jahr                   Tax year                                                                   01_prepare_tpp_2018_Vollerhebung
***   event_time             Years relative to birth of 1st child (+10, birth = 10)                     02_sample_restrictions
***   by_child1-3            Birth year of the 1st / 2nd / 3rd child                                    02_sample_restrictions
***   FAlter, MAlter         Age woman / man at end of year                                             01_prepare_tpp_2018_Vollerhebung
***   Finc, Minc             Wage + entrepreneurial income woman / man, CPI-adjusted                    02_sample_restrictions
***   FinData, MinData       Woman / man observed in data this year                                     02_sample_restrictions
***   Fmainincome            Main income woman (1 wage, 2 (or 21 / 22) entrepr., 3 capital, 4 none)     02_sample_restrictions
***   Mmainincome            Main income man (1 wage, 2 (or 21 / 22) entrepr., 3 capital, 4 none)       02_sample_restrictions
***   DPreLaborInc(_M)       Woman (man): main income wage in pre-birth year                            02_sample_restrictions
***   DPreEntrInc(_M)        Woman (man): main income entrepreneurial in pre-birth year                 02_sample_restrictions
***   DSingle                Single filer (1 = yes, 0 = couple)                                         01_prepare_tpp_2018_Vollerhebung
***   bl, DWest              Federal state, West Germany                                                01_prepare_tpp_2018_Vollerhebung
***
*** VARIABLES IN THE OUTPUT (one row per person; household-level helpers with prefix F / M are dropped)
***   Variable               Description
***   pid                    Personal ID (Steuerfnr * 10 + 1 woman / + 2 man)
***   Steuerfnr              Household ID
***   sex                    "F" = woman, "M" = man
***   group                  Group in t-1: 1 employed, 2 self-employed
***   age_pre                Age in t-1
***   age_birth              Age at first birth (age in t = 0)
***   by1                    Birth year of the first child
***   inc_pre1               Own income (Finc / Minc) in t-1
***   inc_pre12              Own income, mean over t-2 and t-1 (missing if not observed in both years)
***   inc_pre1_q             Quintile of inc_pre1 (within sex, EMPL and SE pooled)
***   inc_pre12_q            Quintile of inc_pre12 (within sex, EMPL and SE pooled)
***   bl_pre                 Federal state in t-1
***   DWest_pre              West Germany in t-1
***   nkids                  Number of children observed (max. 3)
***   nkids_t5               Number of children born until t+5
***   married_pre            Married (joint filers) in t-1
***   sp_inc_pre1            Spouse's income in t-1 (married only)
***   sp_inc_pre12           Spouse's income, mean over t-2 and t-1 (married only)
***   sp_inc_pre1_q          Quintile of sp_inc_pre1 (within sex, married only)
***   sp_type_pre            Spouse in t-1: 0 single, 1 employed spouse, 2 self-employed spouse (main income 2,
***                          21 or 22), 3 spouse with capital income, 4 spouse with no income
***   (The person data set above is only kept in memory, it is not saved anymore.)
***
*** VARIABLES GENERATED FOR THE REWEIGHTING (sections 10-12)
***   Variable               Description
***   target                 1 = employed (target group), 0 = self-employed (reweighted)
***   agegr                  Age group in t-1 (1 <25, 2 25-29, 3 30-34, 4 35-39, 5 40+, 9 missing)
***   byr                    Birth year of the first child (9999 = missing)
***   incq                   Own income quintile (inc_pre1_q: Finc / Minc in t-1; 0 = missing)
***   West_cat, bl_cat       West Germany / federal state in t-1 (9 / 99 = missing); not used in the cells
***   sptype                 Spouse type in t-1 (9 = missing)
***   spincq                 Spouse's income quintile (0 single, 1-5, 6 married but missing); not used in cells
***   single, sp_empl, sp_se, sp_cap, sp_noinc   Spouse type indicators; not used in the cells
***   married_cat            Married in t-1 (0 no, 1 yes, 9 missing)
***   nE, nS                 Number of employed / self-employed within sex
***   cell                   Cell (sex x $cellvars)
***   nE_c, nS_c             Number of employed / self-employed in the cell
***   w_cell                 Cell weight (employed 1, self-employed reweighted, mean 1 within sex)
***   w_cell_F, w_cell_M     w_cell of the woman / the man of the household (saved)
***   pid_F, pid_M           Personal ID of the woman / the man of the household (merge keys, not saved)
***
*** VARIABLES IN reg_sample_balanced_rw.dta
***   Steuerfnr Jahr event_time Finc Minc FAlter MAlter FinData MinData DPreLaborInc DPreEntrInc DPreLaborInc_M
***   DPreEntrInc_M w_cell_F w_cell_M
********************************************************************************************************************


********************************************************************************************************************
*** 0. Load the household panel (only the variables needed)
********************************************************************************************************************

*** Name of the household panel (change here if you use another version, e.g. reg_sample_balanced_ags)
local hh_file "reg_sample_balanced"

use Steuerfnr Jahr event_time by_child1 by_child2 by_child3					///
	FAlter MAlter Finc Minc FinData MinData Fmainincome Mmainincome			///
	DPreLaborInc DPreEntrInc DPreLaborInc_M DPreEntrInc_M					///
	DSingle bl DWest														///
	using "$arbeitsdatenpfad/`hh_file'.dta", clear

*** Check: Steuerfnr is a whole number and small enough for the personal ID (stored as long)
assert Steuerfnr == round(Steuerfnr)
assert Steuerfnr < 200000000

*** Event times (event_time shifted by +10 in 02: birth = 10)
global pre2  8		// t-2
global pre1  9		// t-1 (pre-birth year)
global birth 10		// t = 0 (year of the first birth)

global incvar pre1

sort Steuerfnr Jahr


********************************************************************************************************************
*** 1. Groups in t-1: employed (1) / self-employed (2)
********************************************************************************************************************
*** DPre... are already constant within the household (from 02)

gen Fgroup = .
replace Fgroup = 1 if DPreLaborInc == 1		// employed
replace Fgroup = 2 if DPreEntrInc == 1		// self-employed

gen Mgroup = .
replace Mgroup = 1 if DPreLaborInc_M == 1
replace Mgroup = 2 if DPreEntrInc_M == 1


********************************************************************************************************************
*** 2. Age in t-1, age at first birth, birth year of the first child
********************************************************************************************************************

*** Age in t-1 (value of t-1, copied to all years of the household)
gen temp = FAlter if event_time == 9
bys Steuerfnr: egen Fage_pre = max(temp)
drop temp

gen temp = MAlter if event_time == 9
bys Steuerfnr: egen Mage_pre = max(temp)
drop temp

*** Age at first birth (age in t = 0); same information as age in t-1 (+1)
gen temp = FAlter if event_time == 10
bys Steuerfnr: egen Fage_birth = max(temp)
drop temp

gen temp = MAlter if event_time == 10
bys Steuerfnr: egen Mage_birth = max(temp)
drop temp

*** Birth year of the first child (already constant within the household)
gen by1 = by_child1


********************************************************************************************************************
*** 3. Own income: (a) in t-1, (b) mean over t-2 and t-1
********************************************************************************************************************
*** Income = Finc / Minc (wage + entrepreneurial income, CPI-adjusted), as the main outcome of the event studies.
*** Only years in which the person is observed (FinData / MinData == 1).

*** (a) Income in t-1
gen temp = Finc if event_time == 9 & FinData == 1
bys Steuerfnr: egen Finc_pre1 = max(temp)
drop temp

gen temp = Minc if event_time == 9 & MinData == 1
bys Steuerfnr: egen Minc_pre1 = max(temp)
drop temp

*** (b) Mean income over t-2 and t-1 (missing if income is not observed in BOTH years)
gen temp = Finc if inlist(event_time, 8, 9) & FinData == 1
bys Steuerfnr: egen Finc_pre12 = mean(temp)			// mean of the non-missing years
bys Steuerfnr: egen temp_n = count(temp)				// number of years with income
replace Finc_pre12 = . if temp_n < 2					// require both years
drop temp temp_n

gen temp = Minc if inlist(event_time, 8, 9) & MinData == 1
bys Steuerfnr: egen Minc_pre12 = mean(temp)
bys Steuerfnr: egen temp_n = count(temp)
replace Minc_pre12 = . if temp_n < 2
drop temp temp_n


********************************************************************************************************************
*** 4. Region in t-1 (household level)
********************************************************************************************************************

gen temp = bl if event_time == 9
bys Steuerfnr: egen bl_pre = max(temp)
drop temp

gen temp = DWest if event_time == 9
bys Steuerfnr: egen DWest_pre = max(temp)
drop temp


********************************************************************************************************************
*** 5. Number of children (household level)
********************************************************************************************************************
*** Attention: children 2 and 3 are born after the first birth (outcome of the birth, see open points).
*** The data contain the birth years of at most three children.

gen nkids = (by_child1 != .) + (by_child2 != .) + (by_child3 != .)

*** Children born until t+5 (end of the balanced window)
gen nkids_t5 = (by_child1 != .) 									///
			 + (by_child2 != . & by_child2 <= by_child1 + 5)		///
			 + (by_child3 != . & by_child3 <= by_child1 + 5)


********************************************************************************************************************
*** 6. Marital status in t-1 (household level)
********************************************************************************************************************
*** Married = joint filers (DSingle == 0) in t-1

gen temp = (DSingle == 0) if event_time == 9 & DSingle != .
bys Steuerfnr: egen married_pre = max(temp)
drop temp


********************************************************************************************************************
*** 7. Spouse: income and type of main income in t-1
********************************************************************************************************************
*** For the woman the spouse is the man of the same household, for the man the woman. Only if married in t-1.

*** Main income of the woman / the man in t-1
gen temp = Fmainincome if event_time == 9
bys Steuerfnr: egen Fmain_pre = max(temp)
drop temp

gen temp = Mmainincome if event_time == 9
bys Steuerfnr: egen Mmain_pre = max(temp)
drop temp

*** Type of a person by main income in t-1: 1 employed, 2 self-employed (2, 21 or 22), 3 capital, 4 no income
foreach sx in F M {
	gen `sx'type_pre = .
	replace `sx'type_pre = 1 if `sx'main_pre == 1
	replace `sx'type_pre = 2 if inlist(`sx'main_pre, 2, 21, 22)
	replace `sx'type_pre = 3 if `sx'main_pre == 3
	replace `sx'type_pre = 4 if `sx'main_pre == 4
}

*** Spouse type in t-1: 0 single, 1 employed, 2 self-employed, 3 capital income, 4 no income
gen Fsp_type_pre = 0 if married_pre == 0
replace Fsp_type_pre = Mtype_pre if married_pre == 1		// woman's spouse = man

gen Msp_type_pre = 0 if married_pre == 0
replace Msp_type_pre = Ftype_pre if married_pre == 1		// man's spouse = woman

*** Spouse's income (married only)
gen Fsp_inc_pre1  = Minc_pre1  if married_pre == 1
gen Msp_inc_pre1  = Finc_pre1  if married_pre == 1
gen Fsp_inc_pre12 = Minc_pre12 if married_pre == 1
gen Msp_inc_pre12 = Finc_pre12 if married_pre == 1


********************************************************************************************************************
*** 8. One row per household, personal IDs, one row per person (women and men stacked)
********************************************************************************************************************

*** All variables above are constant within the household: keep one row per household
bys Steuerfnr: keep if _n == 1

*** Women: only those employed or self-employed in t-1
preserve
	keep if Fgroup != .
	gen long pid = Steuerfnr * 10 + 1
	gen str1 sex = "F"
	rename (Fgroup Fage_pre Fage_birth Fsp_inc_pre1 Fsp_inc_pre12 Fsp_type_pre)		///
		   (group  age_pre  age_birth  sp_inc_pre1  sp_inc_pre12  sp_type_pre)
	rename 	Finc_pre12 inc_pre12
	rename 	Finc_pre1 inc_pre1
		   
	keep pid Steuerfnr sex group age_pre age_birth by1 inc_pre1 inc_pre12 bl_pre DWest_pre nkids nkids_t5	///
		 married_pre sp_inc_pre1 sp_inc_pre12 sp_type_pre
	tempfile persons_F
	save `persons_F'
restore

*** Men: only those employed or self-employed in t-1
keep if Mgroup != .
gen long pid = Steuerfnr * 10 + 2
gen str1 sex = "M"
rename (Mgroup Mage_pre Mage_birth Msp_inc_pre1 Msp_inc_pre12 Msp_type_pre)		///
	   (group  age_pre  age_birth  sp_inc_pre1  sp_inc_pre12  sp_type_pre)
rename 	Minc_pre12 inc_pre12   
rename 	Minc_pre1 inc_pre1	   
	   
keep pid Steuerfnr sex group age_pre age_birth by1 inc_pre1 inc_pre12 bl_pre DWest_pre nkids nkids_t5	///
	 married_pre sp_inc_pre1 sp_inc_pre12 sp_type_pre

*** Stack women and men
append using `persons_F'

** Keep only employed and self-employed
keep if group == 1 | group == 2


isid pid					// check: one row per person
order pid Steuerfnr sex group
sort pid


********************************************************************************************************************
*** 9. Income quintiles within sex, labels, save
********************************************************************************************************************
*** Quintiles within sex, EMPL and SE pooled (same cut-offs for both groups). Spouse's income: married only.

foreach v in inc_pre1 inc_pre12 sp_inc_pre1 {
	gen `v'_q = .
	foreach sx in F M {
		xtile temp = `v' if sex == "`sx'", nquantiles(5)
		replace `v'_q = temp if sex == "`sx'"
		drop temp
	}
}

*** Labels
label define group 1 "Employed" 2 "Self-employed"
label values group group
label define sp_type 0 "Single" 1 "Spouse employed" 2 "Spouse self-employed" 3 "Spouse capital income" ///
					 4 "Spouse no income"
label values sp_type_pre sp_type

label variable pid				"Persönliche ID (Steuerfnr*10 + 1 Frau / + 2 Mann)"
label variable Steuerfnr		"Haushalts-ID (Steuerfall)"
label variable sex				"Geschlecht (F/M)"
label variable group			"Gruppe t-1 (1 angestellt, 2 selbständig)"
label variable age_pre			"Alter in t-1"
label variable age_birth		"Alter bei erster Geburt"
label variable by1				"Geburtsjahr erstes Kind"
label variable inc_pre1			"Einkommen t-1"
label variable inc_pre12		"Einkommen Mittel t-2, t-1"
label variable inc_pre1_q		"Einkommensquintil t-1 (innerhalb Geschlecht)"
label variable inc_pre12_q		"Einkommensquintil Mittel t-2, t-1 (innerhalb Geschlecht)"
label variable bl_pre			"Bundesland t-1"
label variable DWest_pre		"Westdeutschland t-1"
label variable nkids			"Anzahl Kinder (max. 3)"
label variable nkids_t5			"Anzahl Kinder bis t+5"
label variable married_pre		"Verheiratet t-1"
label variable sp_inc_pre1		"Einkommen Ehepartner/in t-1"
label variable sp_inc_pre12		"Einkommen Ehepartner/in Mittel t-2, t-1"
label variable sp_inc_pre1_q	"Einkommensquintil Ehepartner/in t-1 (innerhalb Geschlecht)"
label variable sp_type_pre		"Typ Ehepartner/in t-1"

*** Overview (log only, not for release)
tab sex group, m
tab sp_type_pre group if sex == "F", m
tab sp_type_pre group if sex == "M", m
bys sex: tabstat age_pre inc_pre1 inc_pre12 married_pre DWest_pre nkids, by(group) stat(mean p50 n)

*** Target group: 1 = employed (target), 0 = self-employed (reweighted)
gen target = .
replace target = 1 if group == 1
replace target = 0 if group == 2

*** Age groups in t-1
gen agegr = 9										// missing
replace agegr = 1 if age_pre <  25
replace agegr = 2 if inrange(age_pre, 25, 29)
replace agegr = 3 if inrange(age_pre, 30, 34)
replace agegr = 4 if inrange(age_pre, 35, 39)
replace agegr = 5 if age_pre >= 40 & age_pre != .

*** Birth year of the first child
gen byr = by1
replace byr = 9999 if by1 == .

*** Own income quintile (income measure chosen in section 0); 0 = missing
gen incq = inc_${incvar}_q
replace incq = 0 if incq == .

*** Region in t-1
gen West_cat = DWest_pre
replace West_cat = 9 if West_cat == .
gen bl_cat = bl_pre
replace bl_cat = 99 if bl_cat == .

*** Spouse type in t-1; 9 = missing
gen sptype = sp_type_pre
replace sptype = 9 if sptype == .

*** Spouse's income quintile: 0 single, 1-5 quintile, 6 married but spouse's income missing
gen spincq = sp_inc_pre1_q
replace spincq = 0 if married_pre != 1
replace spincq = 6 if married_pre == 1 & sp_inc_pre1_q == .

*** Indicators for the table (means = shares); missing if the spouse type is missing
gen single   = (sp_type_pre == 0) if sp_type_pre != .
gen sp_empl  = (sp_type_pre == 1) if sp_type_pre != .
gen sp_se    = (sp_type_pre == 2) if sp_type_pre != .
gen sp_cap   = (sp_type_pre == 3) if sp_type_pre != .
gen sp_noinc = (sp_type_pre == 4) if sp_type_pre != .


*******************************************************************************
*******************************************************************************
*** BEGIN REWEIGHTING
*******************************************************************************
*******************************************************************************

* define cells

global cellvars agegr byr incq married_cat

* keep only relevant variables
keep pid sex target agegr byr incq sptype
keep if target != .

* Married in t-1
gen married_cat = 9
replace married_cat = 0 if sptype == 0
replace married_cat = 1 if inrange(sptype, 1, 4)

* Number of EMPL/ SE per sex
bys sex: egen nE = total(target == 1)
bys sex: egen nS = total(target == 0)

* cells within sex
egen cell = group(sex $cellvars)
bys cell: egen nE_c = total(target == 1)
bys cell: egen nS_c = total(target == 0)

* Weight: EMPL = 1, SE = share EMPL in cell / share SE in cell
gen w_cell = 1 if target == 1
replace w_cell = (nE_c / nE) / (nS_c / nS) if target == 0

* Normalize SE weights to mean 1 within sex
foreach sx in F M {
	qui sum w_cell if sex == "`sx'" & target == 0
	replace w_cell = w_cell / r(mean) if sex == "`sx'" & target == 0
}



* Check: EMPL in cells without SE, SE with weights 0, weights, effective sample size

foreach sx in F M {
	di as result "Check `sx':"
	count if sex == "`sx'" & target == 1 & nS_c == 0
	count if sex == "`sx'" & target == 0 & nS_c == 0
	sum w_cell if sex == "``sx''" & target == 0, detail
	
	* ESS
	qui sum w_cell if sex == "`sx'" & target == 0
	local sumw = r(sum)
	gen w2 = w_cell^2 if sex == "`sx'" & target == 0
	qui sum w2
	local sumw2 = r(sum)
	drop w2
	
	di "Sum w = `sumw', sum w^2 = `sumw2', ESS = " (`sumw')^2 / `sumw2'
	qui count if sex == "`sx'" & target == 0
	local nse = r(N)
	di "N SE = `nse'"
	
}

keep pid sex target cell w_cell 

*** separate weight variables for women (w_cell_F) and men (w_cell_M) and only the ID and the
*** weight in the files. Before, both files contained w_cell (and sex, target, cell); the second merge does not
*** overwrite existing variables, so the men kept the weight of the woman of their household.
preserve
	keep if sex == "F"
	rename pid pid_F
	rename w_cell w_cell_F
	keep pid_F w_cell_F
	save "$arbeitsdatenpfad/matching_weights_cell_F.dta", replace
restore

preserve
	keep if sex == "M"
	rename pid pid_M
	rename w_cell w_cell_M
	keep pid_M w_cell_M
	save "$arbeitsdatenpfad/matching_weights_cell_M.dta", replace
restore


* Match back to panel

use "$arbeitsdatenpfad/reg_sample_balanced.dta", clear
gen long pid_F = Steuerfnr * 10 + 1
gen long pid_M = Steuerfnr * 10 + 2

merge m:1 pid_F using "$arbeitsdatenpfad/matching_weights_cell_F.dta", keep(master match) gen(_merge_wF)
tab _merge_wF if event_time == 9, m

merge m:1 pid_M using "$arbeitsdatenpfad/matching_weights_cell_M.dta", keep(master match) gen(_merge_wM)
tab _merge_wM if event_time == 9, m

drop _merge_wF _merge_wM
sort Steuerfnr Jahr

keep Steuerfnr Jahr event_time Finc Minc FAlter MAlter FinData MinData DPreLaborInc DPreEntrInc DPreLaborInc_M DPreEntrInc_M w_cell_F w_cell_M


compress
save "$arbeitsdatenpfad/reg_sample_balanced_rw.dta", replace

cap erase "$arbeitsdatenpfad/matching_weights_cell_F.dta"
cap erase "$arbeitsdatenpfad/matching_weights_cell_M.dta"

exit
