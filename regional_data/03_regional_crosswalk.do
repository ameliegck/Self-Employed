*==============================================================================
* Project:       Child Penalties
* Data:          BBSR Umsteigeschluessel Gemeinden 2000-2010 and 2010-2020
* File:          03_regional_crosswalk.do
* Created:       27 Oct 2026
* Last updated:  27 Oct 2026
* Author:        Amelie Grosenick
* Log file:      none
*------------------------------------------------------------------------------
* Purpose:
*   Crosswalk that assigns to every Gemeinde code that existed in any year
*   2000-2020 (status 31.12. of that year) the corresponding Gemeinde and
*   Kreis code at the territorial status of 2005, 2010, 2015 and 2020.
*
* Assignment rule (not given by the BBSR table):
*   The BBSR table only gives proportional shares (area, population,
*   employment) for splitting statistics between old and new units. To get
*   one code per Gemeinde, we use the population shares:
*   - Forward in time (code older than target year): follow the successor
*     that receives the largest population share (split -> main successor).
*     Mergers going forward are unique (all parts go to the new Gemeinde).
*   - Backward in time (code newer than target year): follow the predecessor
*     that contributed the most population (merger -> largest predecessor).
*   - Ties are broken by the smaller code, so results are reproducible.
*
* Structure:
*   0. Settings (input files)
*   1. Import yearly sheets 2000-2001 ... 2019-2020 and stack them
*   2. Build forward links (old -> main new) and backward links (new -> main old)
*   3. Build base panel: every code x every year it existed (2000-2020)
*   4. Chain codes to the target years 2005, 2010, 2015, 2020
*   5. Generate output variables, checks, save as .dta and .xlsx
*
* Input data (folder $data_dir/Regionaldaten/BBSR):
*   umsteigeschluessel-ref-gemeinden-2000-2010.xlsx
*   umsteigeschluessel-ref-gemeinden-2010-2020.xlsx
*   One sheet per year pair "t-t+1". Columns used: A = code 31.12.t,
*   D = population-proportional share, G = population 31.12.t,
*   I = code 31.12.t+1
*
* Output data:
*   $outdir/regional_crosswalk_2000_2020.dta
*   $outdir/regional_crosswalk_2000_2020.xlsx (same data as Excel)
*   ($outdir = $clean_dir from config.do)
*   Variables: gemeindeschluessel jahr gemeinde_2005 gemeinde_2010
*              gemeinde_2015 gemeinde_2020 kreis_2005 kreis_2010
*              kreis_2015 kreis_2020
*
* Outputs for release: no
*
* Open points:
*   - Population unit in column G differs between sheets (1000 vs. 100).
*     This does not matter: G is only compared within one sheet.
*   - kreis_T is the Kreis of the assigned Gemeinde at status T
*     (first 5 digits of the 8-digit AGS).
*   - Input files are read from Data\regional_data_needed and output is
*     saved to $clean_dir, not to $arbeitsdatenpfad
*     (external data, prepared on the PC).
*
* Variables used: code_old (A), share_pop (D), pop_old (G), code_new (I)
*   from the Umsteigeschluessel xlsx
* Variables generated: see output data
*==============================================================================

clear all
set more off
capture log close


*------------------------------------------------------------------------------
* 0. Settings
*------------------------------------------------------------------------------

* Folders: set in config.do (copy config_template.do to config.do; run this file from the regional_data folder)
*   $data_dir  = main data folder (contains Regionaldaten/BBSR with the Umsteigeschluessel files)
*   $clean_dir = folder for the cleaned regional data
do "config.do"
local indir "$data_dir/Regionaldaten/BBSR"
global outdir "$clean_dir"

* The Gemeinde keys are split into two files:
* file_a = sheets 2000-2001 ... 2009-2010, file_b = sheets 2010-2011 ... 2019-2020
local file_a "`indir'/umsteigeschluessel-ref-gemeinden-2000-2010.xlsx"
local file_b "`indir'/umsteigeschluessel-ref-gemeinden-2010-2020.xlsx"


*------------------------------------------------------------------------------
* 1. Import yearly sheets 2000-2001 ... 2019-2020 and stack them
*------------------------------------------------------------------------------

tempfile links
forvalues t = 2000/2019 {
    local t1 = `t' + 1

    * Pick the file that contains sheet "t-t+1"
    local infile "`file_a'"
    if `t' >= 2010 local infile "`file_b'"

    * Import sheet "t-t+1" without the first header row
    import excel using "`infile'", sheet("`t'-`t1'") cellrange(A2) clear

    * Keep old code, population share, old population, new code
    keep A D G I
    rename (A D G I) (code_old share_pop pop_old code_new)

    * Some sheets have a second header row ("Kennziffer"): force turns it
    * into missing, it is dropped below together with empty rows
    destring code_old share_pop pop_old code_new, replace force
    drop if missing(code_old)

    * link_year = t: the link maps status 31.12.t to status 31.12.t+1
    gen link_year = `t'

    * Stack all years
    if `t' > 2000 append using `links'
    save `links', replace
}


*------------------------------------------------------------------------------
* 2. Build forward and backward links
*------------------------------------------------------------------------------

* Forward link: each old code -> new code with the largest population share
* (code_new as tie-breaker so the result is reproducible)
use `links', clear
gsort link_year code_old -share_pop code_new
by link_year code_old: keep if _n == 1
keep link_year code_old code_new
rename (code_old code_new) (cur next)
tempfile fwd
save `fwd'

* Backward link: each new code -> old code that contributed most population
* (population moved = share of the old Gemeinde x its population)
use `links', clear
gen pop_moved = share_pop * pop_old
gsort link_year code_new -pop_moved code_old
by link_year code_new: keep if _n == 1
keep link_year code_new code_old
rename (code_new code_old) (cur prev)
tempfile bwd
save `bwd'


*------------------------------------------------------------------------------
* 3. Base panel: every code x every year it existed (2000-2020)
*------------------------------------------------------------------------------

* Codes of 2020 = new codes of the sheet 2019-2020
use `links', clear
keep if link_year == 2019
keep code_new
rename code_new code
gen jahr = 2020
tempfile y2020
save `y2020'

* Codes of 2000-2019 = old codes of the sheets 2000-2001 ... 2019-2020
use `links', clear
keep link_year code_old
rename (link_year code_old) (jahr code)
append using `y2020'

* One row per code and year (split codes appear several times in the sheets)
duplicates drop code jahr, force


*------------------------------------------------------------------------------
* 4. Chain codes to the target years 2005, 2010, 2015, 2020
*------------------------------------------------------------------------------

foreach T in 2005 2010 2015 2020 {

    * cur = code at the current step of the chain, starts with own code
    gen cur = code

    * Forward: codes from years before T are moved one year at a time.
    * At step s, rows with jahr <= s hold a code valid on 31.12.s.
    local Tm1 = `T' - 1
    forvalues s = 2000/`Tm1' {
        gen link_year = `s'
        merge m:1 cur link_year using `fwd', keep(master match) nogen
        replace cur = next if jahr <= `s' & !missing(next)
        drop next link_year
    }

    * Backward: codes from years after T are moved back one year at a time.
    * At step s, rows with jahr > s hold a code valid on 31.12.s+1.
    forvalues s = 2019(-1)`T' {
        gen link_year = `s'
        merge m:1 cur link_year using `bwd', keep(master match) nogen
        replace cur = prev if jahr > `s' & !missing(prev)
        drop prev link_year
    }

    * Store Gemeinde code at territorial status of year T
    rename cur gemeinde_`T'

    * Kreis code at status T = first 5 digits of the 8-digit AGS
    gen kreis_`T' = floor(gemeinde_`T' / 1000)
}


*------------------------------------------------------------------------------
* 5. Output variables, checks and save
*------------------------------------------------------------------------------

rename code gemeindeschluessel
order gemeindeschluessel jahr gemeinde_* kreis_*
sort gemeindeschluessel jahr

* Labels
label variable gemeindeschluessel "Gemeinde code (status 31.12. of jahr)"
label variable jahr "Year (territorial status 31.12.)"
foreach T in 2005 2010 2015 2020 {
    label variable gemeinde_`T' "Gemeinde code at status 31.12.`T'"
    label variable kreis_`T' "Kreis code at status 31.12.`T'"
}

* Checks: one row per code and year; in the target year the code maps to itself
isid gemeindeschluessel jahr
foreach T in 2005 2010 2015 2020 {
    assert gemeinde_`T' == gemeindeschluessel if jahr == `T'
}

* Gemeindeschlüssel fewer than 8 characters?
tostring gemeindeschluessel, replace
tab gemeindeschluessel if strlen(gemeindeschluessel) < 8
// add leading 0
replace gemeindeschluessel = "0" + gemeindeschluessel if strlen(gemeindeschluessel) == 7

* Check: all codes should now have 8 digits
assert strlen(gemeindeschluessel) == 8

* Kreis fewer than 5 characters?
tostring kreis*, replace
// add leading 0
replace kreis_2005 = "0" + kreis_2005 if strlen(kreis_2005) == 4
replace kreis_2010 = "0" + kreis_2010 if strlen(kreis_2010) == 4
replace kreis_2015 = "0" + kreis_2015 if strlen(kreis_2015) == 4
replace kreis_2020 = "0" + kreis_2020 if strlen(kreis_2020) == 4

* Check: all codes should now have 5 digits
assert strlen(kreis_2005) == 5
assert strlen(kreis_2010) == 5
assert strlen(kreis_2015) == 5
assert strlen(kreis_2020) == 5


compress
save "$outdir/regional_crosswalk_2000_2020.dta", replace

* Save the same data as Excel file (variable names in the first row)
export excel using "$outdir/regional_crosswalk_2000_2020.xlsx", ///
    firstrow(variables) replace

