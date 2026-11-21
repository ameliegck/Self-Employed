********************************************************************************
*** Mikrozensus 2018: data preparation
********************************************************************************
*** Data:          Mikrozensus 2018, Remote SUF
*** Do-file:       1_prep.do (called by 0_master.do)
*** Created:       11 December 2026
*** Last updated:  11 December 2026
*** Author:        Amelie Grosenick
***
*** PURPOSE
***   Loads the raw data, keeps persons in private households and generates all
***   variables used in 2_ and 3_: employment status and self-employment, sector,
***   firm size, hours, income, own children in the household (via the mother /
***   father pointers of the children), start of the current activity,
***   births (women), education, citizenship, partner and the childcare variables.
***
*** INPUT DATA:    $data_raw
*** OUTPUT DATA:   $data_clean/mz2018_prep.dta
***                $temp/mz2018_kids.dta (children per parent, helper file)
***                $temp/mz2018_partner.dta (partner characteristics, helper file)
***
*** NOTES
***   - EF436 is the PERSONAL net income in brackets (F181), EF438 the helper
***     value in euros (used for means).
***   - Ad hoc module 2018 (work and family, EF2800-EF2816) is only asked in a
***     subsample: use weight EF956 for these variables.
***   - The value labels of EF137 (sector) and of the ad hoc variables are shown
***     in the log.
********************************************************************************

* Load data
use "$data_raw", clear

* delete obs that are completely NA "keine Befragung"
keep if FDZ2 != 3

* delete Gemeinschaftsunterkuenfte since they are NA in all vars of interest
keep if EF17 != -1

* variable names with lower case letters (as in the GESIS list) to upper case
capture rename EF179u1 EF179U1
capture rename EF542a EF542A


// *****************************************************************************
// IDs and weights
// *****************************************************************************

// household id: Bundesland, Auswahlbezirk (EF3), Berichtsquartal (EF12),
// Jahresueberhang (EF5U2), number of hh in Auswahlbezirk (EF4) (see GESIS)

egen long hid = group(EF1 EF3 EF12 EF5U2 EF4)
label variable hid "household ID"

// person number within the household

gen pnr = EF5U1
label variable pnr "person number within household"
isid hid pnr

// weights (in 1000 persons)

gen w_main = EF952
label variable w_main "annual standard weight (EF952, in 1000)"
gen w_adhoc = EF956
label variable w_adhoc "annual weight ad hoc subsample 2018 (EF956, in 1000)"
summarize w_main w_adhoc


// *****************************************************************************
// demographics
// *****************************************************************************

// gender (3 = both, used in the tables)

tab EF46, m
gen gender = EF46
label define gender_lbl 1 "male" 2 "female" 3 "both"
label values gender gender_lbl
label variable gender "gender"
tab gender, m

gen female = (gender == 2)
label variable female "female"

// birth year (EF47)

gen byear = EF47 if EF47 > 1900 & EF47 < .
label variable byear "birth year"

// age

gen age = EF44
label variable age "age"

gen agegroup = .
replace agegroup = 1 if inrange(age, 18, 29)
replace agegroup = 2 if inrange(age, 30, 39)
replace agegroup = 3 if inrange(age, 40, 49)
replace agegroup = 4 if inrange(age, 50, 64)
label define agegroup_lbl 1 "18-29" 2 "30-39" 3 "40-49" 4 "50-64"
label values agegroup agegroup_lbl
label variable agegroup "age group"
tab agegroup gender, m

// working age flag

gen wa = inrange(age, 18, 64)
label variable wa "age 18-64"
label define yesno 0 "no" 1 "yes"
label values wa yesno

// Bundesland and East Germany (Berlin counted as West, as in dw04)

gen bula = EF1
label values bula `: value label EF1'
label variable bula "Bundesland"
gen east = (bula >= 12 & bula <= 16)
label values east yesno
label variable east "East Germany (without Berlin)"
tab east, m

// civil status

gen civilstatus = EF49 if EF49 > 0
label values civilstatus `: value label EF49'
label variable civilstatus "civil status"
tab civilstatus gender, m

// couple: person has a partner or spouse in the household (EF57 / EF51 give the person number)

gen couple = (EF57 >= 1 | EF51 >= 1)
label values couple yesno
label variable couple "partner or spouse in household"
tab couple gender, m


// *****************************************************************************
// employment status and self-employment
// *****************************************************************************

// labor force status (1 employed, 2 unemployed, 3 job-seeking non-employed, 4 other non-employed)

tab EF29, m
gen employed = (EF29 == 1)
label values employed yesno
label variable employed "employed (EF29 = 1)"

// Stellung im Beruf (EF117)
/*
   1 Selbststaendiger ohne Beschaeftigte
   2 Selbststaendiger mit Beschaeftigten
   3 Unbezahlt mithelfender Familienangehoeriger
   4 Beamter, Richter
   5 Angestellter
   6 Arbeiter, Heimarbeiter
   9 Zeit-/Berufssoldat
  12 Geringfuegig beschaeftigter Schueler, Student, Rentner
  13 Auszubildender
  14 Beamtenanwaerter
  15 Volontaer, Trainee, Praktikum
  16 freiwilliger Wehrdienst
  17 Bundesfreiwilligendienst
*/

tab EF117, m
gen stib = EF117 if EF117 > 0
label values stib `: value label EF117'
label variable stib "Stellung im Beruf (EF117)"

// self-employed (with or without employees)

gen selfemp = inlist(EF117, 1, 2)
label values selfemp yesno
label variable selfemp "self-employed"

gen selfemp_emp = (EF117 == 2) if selfemp == 1
label define selfemp_emp_lbl 0 "without employees" 1 "with employees"
label values selfemp_emp selfemp_emp_lbl
label variable selfemp_emp "self-employed with employees"

// employment group

gen empgroup = .
replace empgroup = 1 if EF117 == 1
replace empgroup = 2 if EF117 == 2
replace empgroup = 3 if inlist(EF117, 4, 5, 6, 9, 14)
replace empgroup = 4 if inlist(EF117, 3, 12, 13, 15, 16, 17)
label define empgroup_lbl 1 "self-employed without employees" 2 "self-employed with employees" ///
	3 "employee (incl. civil servants)" 4 "other employed (family workers, apprentices, etc.)"
label values empgroup empgroup_lbl
label variable empgroup "employment group"
tab empgroup gender if employed == 1, m

// samples

gen sample_emp = (employed == 1 & wa == 1 & empgroup < .)
label values sample_emp yesno
label variable sample_emp "employed, age 18-64"

gen sample_se = (sample_emp == 1 & selfemp == 1)
label values sample_se yesno
label variable sample_se "self-employed, age 18-64"

tab sample_emp gender, m
tab sample_se gender, m
tab selfemp_emp gender if sample_se == 1, m


// *****************************************************************************
// firm, hours, sector
// *****************************************************************************

// firm size: number of persons working in the firm (EF122)
/*
   1-10 exact number, 11 11-19, 12 20-49, 13 50-249, 14 250-499, 15 500+, 99 no info
*/

tab EF122 if sample_se == 1, m
gen firmsize = .
replace firmsize = 1 if EF122 == 1
replace firmsize = 2 if inrange(EF122, 2, 4)
replace firmsize = 3 if inrange(EF122, 5, 9)
replace firmsize = 4 if inlist(EF122, 10, 11)
replace firmsize = 5 if EF122 == 12
replace firmsize = 6 if inrange(EF122, 13, 15)
label define firmsize_lbl 1 "1 person" 2 "2-4" 3 "5-9" 4 "10-19" 5 "20-49" 6 "50+"
label values firmsize firmsize_lbl
label variable firmsize "persons working in the firm"
tab firmsize gender if sample_se == 1, m

// normal weekly working hours (EF131, class midpoints above 50 as in dw01)

gen hours = EF131 if EF131 > 0 & EF131 < 99
replace hours = (51 + 52) / 2 if EF131 == 52
replace hours = (56 + 57) / 2 if EF131 == 56
replace hours = (58 + 59) / 2 if EF131 == 58
replace hours = (61 + 64) / 2 if EF131 == 64
replace hours = (66 + 69) / 2 if EF131 == 66
replace hours = (71 + 74) / 2 if EF131 == 72
replace hours = (75 + 79) / 2 if EF131 == 75
replace hours = (81 + 89) / 2 if EF131 == 84
replace hours = (90 + 97) / 2 if EF131 == 90
label variable hours "normal weekly working hours"

gen hoursgroup = .
replace hoursgroup = 1 if hours < 15
replace hoursgroup = 2 if inrange(hours, 15, 24.9)
replace hoursgroup = 3 if inrange(hours, 25, 34.9)
replace hoursgroup = 4 if inrange(hours, 35, 44.9)
replace hoursgroup = 5 if inrange(hours, 45, 54.9)
replace hoursgroup = 6 if hours >= 55 & hours < .
label define hoursgroup_lbl 1 "<15" 2 "15-24" 3 "25-34" 4 "35-44" 5 "45-54" 6 "55+"
label values hoursgroup hoursgroup_lbl
label variable hoursgroup "normal weekly working hours, groups"
tab hoursgroup empgroup if sample_emp == 1, m
tabstat hours if sample_emp == 1, by(empgroup) stat(n mean p50 min max)

// part-time (EF129: 1 full-time, 2 part-time, 9 no info)

gen parttime = (EF129 == 2) if inlist(EF129, 1, 2)
label values parttime yesno
label variable parttime "part-time (self-reported)"
tab parttime gender if sample_se == 1, m

// part-time reason (EF130, 7 = Betreuung von Kindern)

gen ptreason = EF130 if EF130 > 0
label values ptreason `: value label EF130'
label variable ptreason "reason for part-time work"
tab ptreason gender if sample_se == 1 & parttime == 1, m

gen pt_childcare = (EF130 == 7) if parttime == 1 & EF130 > 0 & EF130 != 9
label values pt_childcare yesno
label variable pt_childcare "part-time because of childcare"

// start of the current activity (EF127 year, EF128 month)
/* for the self-employed: start of the current self-employment (not the first
   self-employment ever); early years are grouped in the original (e.g. "1959
   und frueher"), 9999 = no info */

tab EF127 if sample_se == 1, m
gen start_year = EF127 if inrange(EF127, 1900, 2018)
label variable start_year "start of current activity, year"
gen start_month = EF128 if inrange(EF128, 1, 12)
label variable start_month "start of current activity, month"

// years in the current activity

gen years_act = 2018 - start_year
gen years_actgroup = .
replace years_actgroup = 1 if inrange(years_act, 0, 1)
replace years_actgroup = 2 if inrange(years_act, 2, 4)
replace years_actgroup = 3 if inrange(years_act, 5, 9)
replace years_actgroup = 4 if inrange(years_act, 10, 19)
replace years_actgroup = 5 if years_act >= 20 & years_act < .
label define years_actgroup_lbl 1 "0-1 years" 2 "2-4 years" 3 "5-9 years" 4 "10-19 years" 5 "20+ years"
label values years_actgroup years_actgroup_lbl
label variable years_actgroup "years in current activity"
tab years_actgroup gender if sample_se == 1, m

// age at start of the current activity

gen age_start = start_year - byear
replace age_start = . if age_start < 14
label variable age_start "age at start of current activity"
gen age_startgroup = .
replace age_startgroup = 1 if age_start < 25
replace age_startgroup = 2 if inrange(age_start, 25, 29)
replace age_startgroup = 3 if inrange(age_start, 30, 34)
replace age_startgroup = 4 if inrange(age_start, 35, 39)
replace age_startgroup = 5 if inrange(age_start, 40, 44)
replace age_startgroup = 6 if inrange(age_start, 45, 49)
replace age_startgroup = 7 if age_start >= 50 & age_start < .
label define age_startgroup_lbl 1 "<25" 2 "25-29" 3 "30-34" 4 "35-39" 5 "40-44" 6 "45-49" 7 "50+"
label values age_startgroup age_startgroup_lbl
label variable age_startgroup "age at start of current activity"
tabstat age_start if sample_se == 1, by(gender) stat(n mean p50 min max)

// check: EF117 (status) and EF127 (start) both refer to the current main activity
// in the reference week -> start year should be available for (almost) all SE

tab years_actgroup empgroup if sample_emp == 1, m
count if sample_se == 1 & start_year == .

// freelancer (Freiberufler) in the main activity (EF542a)

capture confirm variable EF542A
if _rc == 0 {
	tab EF542A if sample_se == 1, m
	gen freib = EF542A if EF542A >= 0
	label values freib `: value label EF542A'
}
else gen freib = .
label variable freib "Freiberufler, main activity (EF542a)"

// part-time: no childcare available / affordable (EF179U1)

capture noisily tab EF179U1 if sample_se == 1, m

// sector: Wirtschaftszweig of the firm (EF137, WZ 2008)
/* if EF137 holds WZ divisions (2-digit), they are grouped into the 21 sections A-U;
   if it holds 3-digit groups, the first two digits are used;
   if it already holds sections (max <= 21), it is used as is */

tab EF137 if sample_se == 1, m
gen wz = EF137 if EF137 > 0
label values wz `: value label EF137'
label variable wz "sector, original coding (EF137)"

summarize wz
local wzmax = r(max)
gen wz2 = wz
if `wzmax' > 99 replace wz2 = floor(wz / 10)

gen sector = .
if `wzmax' <= 21 replace sector = wz
if `wzmax' > 21 {
	replace sector = 1 if inrange(wz2, 1, 3)
	replace sector = 2 if inrange(wz2, 5, 9)
	replace sector = 3 if inrange(wz2, 10, 33)
	replace sector = 4 if wz2 == 35
	replace sector = 5 if inrange(wz2, 36, 39)
	replace sector = 6 if inrange(wz2, 41, 43)
	replace sector = 7 if inrange(wz2, 45, 47)
	replace sector = 8 if inrange(wz2, 49, 53)
	replace sector = 9 if inrange(wz2, 55, 56)
	replace sector = 10 if inrange(wz2, 58, 63)
	replace sector = 11 if inrange(wz2, 64, 66)
	replace sector = 12 if wz2 == 68
	replace sector = 13 if inrange(wz2, 69, 75)
	replace sector = 14 if inrange(wz2, 77, 82)
	replace sector = 15 if wz2 == 84
	replace sector = 16 if wz2 == 85
	replace sector = 17 if inrange(wz2, 86, 88)
	replace sector = 18 if inrange(wz2, 90, 93)
	replace sector = 19 if inrange(wz2, 94, 96)
	replace sector = 20 if inrange(wz2, 97, 98)
	replace sector = 21 if wz2 == 99
}
label define sector_lbl ///
	1 "A Agriculture, forestry, fishing" ///
	2 "B Mining" ///
	3 "C Manufacturing" ///
	4 "D Energy supply" ///
	5 "E Water supply, waste" ///
	6 "F Construction" ///
	7 "G Trade, repair of motor vehicles" ///
	8 "H Transport, storage" ///
	9 "I Accommodation, food services" ///
	10 "J Information, communication" ///
	11 "K Finance, insurance" ///
	12 "L Real estate" ///
	13 "M Professional, scientific, technical" ///
	14 "N Administrative, support services" ///
	15 "O Public administration" ///
	16 "P Education" ///
	17 "Q Health, social work" ///
	18 "R Arts, entertainment, recreation" ///
	19 "S Other services" ///
	20 "T Private households" ///
	21 "U Extraterritorial organisations"
label values sector sector_lbl
label variable sector "sector (WZ 2008 section)"
tab sector gender if sample_se == 1, m
drop wz2


// *****************************************************************************
// income
// *****************************************************************************

// personal net income last month, brackets (EF436)

tab EF436 if sample_se == 1, m
gen inc_bracket = EF436 if EF436 > 0
label define inc_lbl ///
	1 "(0;150)" ///
	2 "[150;300)" ///
	3 "[300;500)" ///
	4 "[500;700)" ///
	5 "[700;900)" ///
	6 "[900;1100)" ///
	7 "[1100;1300)" ///
	8 "[1300;1500)" ///
	9 "[1500;1700)" ///
	10 "[1700;2000)" ///
	11 "[2000;2300)" ///
	12 "[2300;2600)" ///
	13 "[2600;2900)" ///
	14 "[2900;3200)" ///
	15 "[3200;3600)" ///
	16 "[3600;4000)" ///
	17 "[4000;4500)" ///
	18 "[4500;5000)" ///
	19 "[5000;5500)" ///
	20 "[5500;6000)" ///
	21 "[6000;7500)" ///
	22 "[7500;10000)" ///
	23 "[10000;18000)" ///
	24 "[18000;inf)" ///
	50 "farmer (selbststaendige Landwirte)" ///
	90 "no income" ///
	99 "no info"
label values inc_bracket inc_lbl
label variable inc_bracket "personal net income last month, bracket (EF436)"
tab inc_bracket gender if sample_se == 1, m

// personal net income in euros (helper value EF438)

gen inc_net = EF438 if EF438 >= 0
replace inc_net = . if inlist(inc_bracket, 50, 99)
label variable inc_net "personal net income last month, euros (EF438)"
tabstat inc_net if sample_emp == 1, by(inc_bracket) stat(n min max mean)

// net income per hour: monthly net income / (normal weekly hours x 4.35 weeks)

gen inc_hour = inc_net / (hours * 4.35) if hours > 0 & inc_net > 0
label variable inc_hour "net income per hour (euros)"
tabstat inc_hour if sample_emp == 1, by(empgroup) stat(n mean p50)

// income quintiles among the self-employed (pooled over gender, weighted)
// note: many ties because the income is in brackets -> quintiles not equally large

xtile inc_q5 = inc_net if sample_se == 1 [pw = w_main], nq(5)
label define incq_lbl 1 "Q1 (lowest)" 2 "Q2" 3 "Q3" 4 "Q4" 5 "Q5 (highest)"
label values inc_q5 incq_lbl
label variable inc_q5 "income quintile among self-employed"
tab inc_q5 gender if sample_se == 1, m
tabstat inc_net if sample_se == 1, by(inc_q5) stat(n min max mean)


// *****************************************************************************
// own children in the household
// *****************************************************************************

/* the children point to their mother (EF53) and father (EF55) by person number;
   own children (all ages and < 15) are counted for each parent; child day care in
   the last 4 weeks (EF2753, 1 yes, 8 no) is taken from the children's records.
   Only children living in the household are observed: children who have moved
   out are missing (mainly for parents aged 45+). */

tab EF2753 if age < 15, m

preserve
gen kid_all = 1
gen kid_u15 = (age < 15)
gen kid_u6 = (age < 6)
gen kid_u3 = (age < 3)
gen kid_kita4w = (EF2753 == 1) if inlist(EF2753, 1, 8) & age < 15
gen age_u15 = age if age < 15

* one row per child and parent: first copy mother, second copy father
expand 2, gen(dad)
gen pnr_parent = EF53 if dad == 0
replace pnr_parent = EF55 if dad == 1
keep if pnr_parent > 0 & pnr_parent < .

collapse (sum) n_kid_all = kid_all n_kid_u15 = kid_u15 n_kid_u6 = kid_u6 n_kid_u3 = kid_u3 ///
	n_kid_kita4w = kid_kita4w (count) n_kid_kitainfo = kid_kita4w ///
	(min) age_youngest = age_u15 by_oldest = byear (max) age_oldest = age, by(hid pnr_parent)
rename pnr_parent pnr
save "$temp/mz2018_kids.dta", replace
restore

merge 1:1 hid pnr using "$temp/mz2018_kids.dta", keep(master match)
tab _merge
drop _merge

foreach v of varlist n_kid_all n_kid_u15 n_kid_u6 n_kid_u3 n_kid_kita4w n_kid_kitainfo {
	replace `v' = 0 if `v' == .
}
label variable n_kid_all "number of own children in hh (all ages)"
label variable n_kid_u15 "number of own children < 15 in hh"
label variable n_kid_u6 "number of own children < 6 in hh"
label variable n_kid_u3 "number of own children < 3 in hh"
label variable n_kid_kita4w "number of own children in day care (last 4 weeks)"
label variable n_kid_kitainfo "number of own children with day care information"
label variable age_youngest "age of youngest own child < 15 in hh"
label variable age_oldest "age of oldest own child in hh"
label variable by_oldest "birth year of oldest own child in hh"

// parent of a child < 15

gen parent = (n_kid_u15 > 0)
label values parent yesno
label variable parent "own child < 15 in hh"
tab parent gender if sample_se == 1, m

// age of the youngest child

gen kidgroup = 0
replace kidgroup = 1 if parent == 1 & age_youngest <= 2
replace kidgroup = 2 if parent == 1 & inrange(age_youngest, 3, 5)
replace kidgroup = 3 if parent == 1 & inrange(age_youngest, 6, 14)
label define kidgroup_lbl 0 "no child < 15" 1 "youngest 0-2" 2 "youngest 3-5" 3 "youngest 6-14"
label values kidgroup kidgroup_lbl
label variable kidgroup "age of youngest own child"
tab kidgroup gender if sample_se == 1, m

// any / share of own children in day care (only parents with day care information)

gen kita_any = (n_kid_kita4w > 0) if n_kid_kitainfo > 0
label values kita_any yesno
label variable kita_any "at least one own child in day care (last 4 weeks)"
gen kita_share = n_kid_kita4w / n_kid_kitainfo if n_kid_kitainfo > 0
label variable kita_share "share of own children in day care (last 4 weeks)"
tab kita_any gender if sample_se == 1, m


// *****************************************************************************
// children: number, age at first birth, timing of self-employment
// *****************************************************************************

// own children in the household (all ages), men and women

gen haskid_hh = (n_kid_all > 0)
label values haskid_hh yesno
label variable haskid_hh "own child in hh (any age)"

gen kids_hh_cat = min(n_kid_all, 3)
label define kidscat_lbl 0 "0" 1 "1" 2 "2" 3 "3+"
label values kids_hh_cat kidscat_lbl
label variable kids_hh_cat "number of own children in hh"

gen kid2_hh = (n_kid_all >= 2) if n_kid_all >= 1
label variable kid2_hh "2+ own children in hh, given 1+"
gen kid3_hh = (n_kid_all >= 3) if n_kid_all >= 1
label variable kid3_hh "3+ own children in hh, given 1+"
gen kid3_hh_2 = (n_kid_all >= 3) if n_kid_all >= 2
label variable kid3_hh_2 "3+ own children in hh, given 2+"
tab kids_hh_cat gender if sample_emp == 1 & inrange(age, 35, 49), m

// age at first birth: oldest own child in the household (the first child only
// if no older child has moved out -> oldest child < 18 is the safer subsample)

gen afb_hh = by_oldest - byear if n_kid_all > 0
replace afb_hh = . if afb_hh < 14
label variable afb_hh "age at birth of oldest own child in hh"
gen oldest_u18 = (age_oldest < 18) if n_kid_all > 0
label values oldest_u18 yesno
label variable oldest_u18 "oldest own child in hh < 18"
tabstat afb_hh if sample_emp == 1, by(gender) stat(n mean p50 min max)

// timing of the start of the current self-employment relative to the first child
// (oldest own child in hh; only parents whose oldest child is < 18)

gen se_timing = .
replace se_timing = 0 if sample_se == 1 & n_kid_all == 0
replace se_timing = 1 if sample_se == 1 & oldest_u18 == 1 & start_year < by_oldest
replace se_timing = 2 if sample_se == 1 & oldest_u18 == 1 & start_year == by_oldest
replace se_timing = 3 if sample_se == 1 & oldest_u18 == 1 & start_year > by_oldest & start_year < .
replace se_timing = 4 if sample_se == 1 & oldest_u18 == 0
label define se_timing_lbl 0 "no own child in hh" 1 "SE started before first child" ///
	2 "SE started in birth year" 3 "SE started after first child" 4 "oldest child 18+ (first child unclear)"
label values se_timing se_timing_lbl
label variable se_timing "start of current SE relative to birth of first child"
tab se_timing gender if sample_se == 1, m

gen se_minus_birth = start_year - by_oldest if sample_se == 1 & oldest_u18 == 1
label variable se_minus_birth "start year of SE minus birth year of first child"
tabstat se_minus_birth, by(gender) stat(n mean p50 min max)

// births of women (EF618 ever given birth, EF619 number of births; women only)

tab EF618 if gender == 2, m
tab EF619 if gender == 2, m
gen ever_birth = (EF618 == 1) if inlist(EF618, 1, 8)
label values ever_birth yesno
label variable ever_birth "woman has given birth (EF618)"

gen n_births = EF619 if EF619 > 0 & EF619 < 20
replace n_births = 0 if ever_birth == 0
label variable n_births "number of births (EF619)"

gen births_cat = min(n_births, 3)
label values births_cat kidscat_lbl
label variable births_cat "number of births"

gen birth2 = (n_births >= 2) if n_births >= 1 & n_births < .
label variable birth2 "2+ births, given 1+"
gen birth3 = (n_births >= 3) if n_births >= 1 & n_births < .
label variable birth3 "3+ births, given 1+"
gen birth3_2 = (n_births >= 3) if n_births >= 2 & n_births < .
label variable birth3_2 "3+ births, given 2+"
tab births_cat empgroup if sample_emp == 1, m


// *****************************************************************************
// education, citizenship, migration
// *****************************************************************************

// highest degree, ISCED 2011 (EF517; e.g. 244 = level 2, 640 = level 6, 999 = no info)

tab EF517 if sample_emp == 1, m
gen isced = EF517 if EF517 > 0 & EF517 < 999
summarize isced
if r(max) > 10 replace isced = floor(isced / 100)
label variable isced "ISCED 2011 level (1-8)"

gen educ3 = .
replace educ3 = 1 if inrange(isced, 0, 2)
replace educ3 = 2 if inrange(isced, 3, 4)
replace educ3 = 3 if inrange(isced, 5, 8)
label define educ3_lbl 1 "low (ISCED 0-2)" 2 "medium (ISCED 3-4)" 3 "high (ISCED 5-8)"
label values educ3 educ3_lbl
label variable educ3 "education"
tab educ3 empgroup if sample_emp == 1, m

gen educ_low = (educ3 == 1) if educ3 < .
gen educ_med = (educ3 == 2) if educ3 < .
gen educ_high = (educ3 == 3) if educ3 < .
gen educ_uni = (isced >= 6) if isced < .
label variable educ_low "education low (ISCED 0-2)"
label variable educ_med "education medium (ISCED 3-4)"
label variable educ_high "education high (ISCED 5-8)"
label variable educ_uni "university degree (ISCED 6-8)"

// German citizenship (EF368, 1 yes, 8 no)

tab EF368 if sample_emp == 1, m
gen german = (EF368 == 1) if inlist(EF368, 1, 8)
label values german yesno
label variable german "German citizenship"

// migration status (EF2009, original categories)

tab EF2009 if sample_emp == 1, m
gen migstat = EF2009 if EF2009 >= 0
label values migstat `: value label EF2009'
label variable migstat "migration status (EF2009)"


// *****************************************************************************
// partner in the household: employment and income
// *****************************************************************************

// person number of the partner (EF57) or spouse (EF51)

gen pnr_partner = EF57 if EF57 >= 1 & EF57 < .
replace pnr_partner = EF51 if pnr_partner == . & EF51 >= 1 & EF51 < .

preserve
keep hid pnr empgroup employed inc_net hours
rename (pnr empgroup employed inc_net hours) (pnr_partner p_empgroup p_employed p_inc_net p_hours)
save "$temp/mz2018_partner.dta", replace
restore

merge m:1 hid pnr_partner using "$temp/mz2018_partner.dta", keep(master match)
tab _merge couple, m
drop _merge

// partner type: 0 no partner, 1 employee, 2 self-employed, 3 other employed, 4 not employed

gen sp_type = .
replace sp_type = 0 if pnr_partner == .
replace sp_type = 1 if p_empgroup == 3
replace sp_type = 2 if inlist(p_empgroup, 1, 2)
replace sp_type = 3 if p_empgroup == 4
replace sp_type = 4 if pnr_partner < . & p_employed == 0
label define sp_type_lbl 0 "no partner" 1 "partner employee" 2 "partner self-employed" ///
	3 "partner other employed" 4 "partner not employed"
label values sp_type sp_type_lbl
label variable sp_type "partner in hh: type"
tab sp_type gender if sample_emp == 1, m

gen sp_none = (sp_type == 0) if sp_type < .
gen sp_empl = (sp_type == 1) if sp_type < .
gen sp_se = (sp_type == 2) if sp_type < .
gen sp_oth = (sp_type == 3) if sp_type < .
gen sp_noemp = (sp_type == 4) if sp_type < .
label variable sp_none "no partner in hh"
label variable sp_empl "partner employee"
label variable sp_se "partner self-employed"
label variable sp_oth "partner other employed"
label variable sp_noemp "partner not employed"
label variable p_inc_net "partner's net income (euros)"
label variable p_hours "partner's weekly hours"

// married (or registered partnership), as in the tax data (joint filers)

gen married = inlist(civilstatus, 2, 5) if civilstatus < .
label values married yesno
label variable married "married / registered partnership"


// *****************************************************************************
// ad hoc module 2018: work and family (asked in a subsample)
// *****************************************************************************

// in ad hoc subsample: valid answer to EF2800 (own children < 15 in hh)

tab EF2800, m
gen adhoc = (EF2800 > 0 & EF2800 < .)
label values adhoc yesno
label variable adhoc "in ad hoc subsample 2018"
tab adhoc sample_se, m
summarize w_adhoc if adhoc == 1


// *****************************************************************************
// keep and save
// *****************************************************************************

/* ad hoc variables (only those in the data are kept):
   EF2800 own children < 15 in hh
   EF2801 care for own children < 15 in another hh
   EF2802 use of childcare services
   EF2803 reason for not using childcare services
   EF2805 care for relatives 15+ in need of care
   EF2806 effect of care responsibilities on employment
   EF2807 flexible working time for care: possible
   EF2808 days off for care: possible
   EF2809 main obstacle to reconcile work and care
   EF2810 not employed because of care
   EF2811 work interruption >= 1 month for childcare
   EF2812 parental leave
   EF2813 duration of the interruption
   EF2814 care for sick / disabled / older relatives
   EF2815 work interruption >= 1 month for this care
   EF2816 work reduced >= 1 month for this care */

local adhocvars EF2800 EF2801 EF2802 EF2803 EF2805 EF2806 EF2807 EF2808 EF2809 EF2810 ///
	EF2811 EF2812 EF2813 EF2814 EF2815 EF2816 EF179U1
local adhoc_keep
foreach v of local adhocvars {
	capture confirm variable `v'
	if _rc == 0 local adhoc_keep `adhoc_keep' `v'
	if _rc != 0 di as error "variable `v' not in the data set"
}

keep hid pnr w_main w_adhoc gender age agegroup wa bula east civilstatus couple ///
	employed stib selfemp selfemp_emp empgroup sample_emp sample_se ///
	firmsize EF122 hours hoursgroup inc_hour parttime ptreason pt_childcare wz sector ///
	inc_bracket inc_net inc_q5 ///
	n_kid_u15 n_kid_u6 n_kid_u3 n_kid_kita4w n_kid_kitainfo age_youngest parent kidgroup kita_any kita_share ///
	female byear start_year start_month years_act years_actgroup age_start age_startgroup freib ///
	n_kid_all age_oldest by_oldest haskid_hh kids_hh_cat kid2_hh kid3_hh kid3_hh_2 afb_hh oldest_u18 ///
	se_timing se_minus_birth ever_birth n_births births_cat birth2 birth3 birth3_2 ///
	isced educ3 educ_low educ_med educ_high educ_uni german migstat ///
	pnr_partner p_empgroup p_employed p_inc_net p_hours sp_type sp_none sp_empl sp_se sp_oth sp_noemp married ///
	adhoc `adhoc_keep'

compress
save "$data_clean/mz2018_prep.dta", replace
