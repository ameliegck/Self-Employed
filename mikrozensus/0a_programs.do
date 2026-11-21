********************************************************************************
*** Mikrozensus 2018: helper programs for tables and Excel export
********************************************************************************
*** Do-file:       0a_programs.do (called by 0_master.do)
*** Author:        Amelie Grosenick
***
*** PURPOSE
***   Defines three programs used in 2_ and 3_. All tables are always split by
***   gender: 1 male, 2 female, 3 both (all observations a second time).
***   Each table is listed in the log and saved as one sheet of an Excel file.
***
***   mz_share var [if], w(weight) file(xlsx) sheet(name) [by(groups)]
***     Distribution of a categorical variable. Negative codes (Entfaellt) and
***     missings are dropped. Columns:
***       N         unweighted number of observations in the cell
***       N_group   unweighted number of observations in the group
***       share     N / N_group (unweighted)
***       N_w       weighted number (sum of weights, in 1000 persons)
***       N_w_group weighted number in the group
***       share_w   N_w / N_w_group (weighted)
***       code      numeric code of the category (label in the column before)
***
***   mz_mean vars [if], w(weight) file(xlsx) sheet(name) [by(groups)]
***     Means of numeric variables (a mean of a 0/1 variable is a share).
***     Columns: N, mean_unw, sd_unw (unweighted), N_w, mean_w (weighted).
***
***   Option nosplit (both programs): only gender "both", e.g. for the share of
***   women (mean of female) or the gender distribution within groups.
***
***   mz_gap var [if], w(weight) file(xlsx) sheet(name) [by(groups)]
***     Raw gender gap of a numeric variable (men minus women). Columns:
***       N_m, N_f, mean_m, mean_f (unweighted), gap = mean_m - mean_f,
***       gap_rel = 1 - mean_f / mean_m; the same with suffix _w (weighted).
***
***   mz_readme, file(xlsx)
***     Writes a sheet "readme" that explains the columns.
********************************************************************************


// *****************************************************************************
// mz_share: distribution of a categorical variable
// *****************************************************************************

capture program drop mz_share
program define mz_share
	syntax varname [if], W(varname) FILE(string) SHEET(string) [BY(varlist) NOSPLIT]

	preserve

	* sample and valid answers only (negative codes = not applicable)
	if `"`if'"' != "" keep `if'
	keep if `varlist' >= 0 & !missing(`varlist') & !missing(`w')
	foreach b of local by {
		keep if !missing(`b')
	}
	if _N == 0 {
		di as error "mz_share: no observations for `varlist' (sheet `sheet')"
		restore
		exit
	}

	* add all observations a second time as gender "both" (nosplit: only "both")
	if "`nosplit'" == "" {
		expand 2, gen(copy)
		replace gender = 3 if copy == 1
	}
	else replace gender = 3

	* counts per cell (unweighted and weighted)
	gen one = 1
	gen wgt = `w'
	collapse (sum) N = one N_w = wgt, by(gender `by' `varlist')

	* shares within gender (and group)
	bys gender `by': egen N_group = total(N)
	bys gender `by': egen N_w_group = total(N_w)
	gen share = N / N_group
	gen share_w = N_w / N_w_group
	gen code = `varlist'

	* show and export
	order gender `by' `varlist' code N N_group share N_w N_w_group share_w
	sort gender `by' `varlist'
	format share share_w %6.4f
	format N_w N_w_group %12.1f
	di _n as text "Table: `sheet' (`varlist', weight `w')"
	list, sepby(gender `by') noobs abbreviate(12)

	capture confirm file "`file'"
	if _rc != 0 export excel using "`file'", sheet("`sheet'") firstrow(variables)
	else export excel using "`file'", sheet("`sheet'") sheetreplace firstrow(variables)

	restore
end


// *****************************************************************************
// mz_mean: means of numeric variables
// *****************************************************************************

capture program drop mz_mean
program define mz_mean
	syntax varlist(numeric) [if], W(varname) FILE(string) SHEET(string) [BY(varlist) NOSPLIT]

	preserve

	* sample
	if `"`if'"' != "" keep `if'
	keep if !missing(`w')
	foreach b of local by {
		keep if !missing(`b')
	}

	* add all observations a second time as gender "both" (nosplit: only "both")
	if "`nosplit'" == "" {
		expand 2, gen(copy)
		replace gender = 3 if copy == 1
	}
	else replace gender = 3
	gen wgt = `w'

	tempfile base results
	save `base'

	* one block of rows per variable
	local first = 1
	foreach v of local varlist {
		use `base', clear
		keep if !missing(`v')
		if _N == 0 continue
		gen one = 1
		gen wx = wgt * `v'
		collapse (sum) N = one N_w = wgt wx (mean) mean_unw = `v' (sd) sd_unw = `v', by(gender `by')
		gen mean_w = wx / N_w
		drop wx
		gen variable = "`v'"
		if `first' == 0 append using `results'
		save `results', replace
		local first = 0
	}
	if `first' == 1 {
		di as error "mz_mean: no observations (sheet `sheet')"
		restore
		exit
	}

	* show and export
	use `results', clear
	order variable gender `by' N mean_unw sd_unw N_w mean_w
	sort variable gender `by'
	format mean_unw sd_unw mean_w %10.3f
	format N_w %12.1f
	di _n as text "Table: `sheet' (weight `w')"
	list, sepby(variable gender) noobs abbreviate(12)

	capture confirm file "`file'"
	if _rc != 0 export excel using "`file'", sheet("`sheet'") firstrow(variables)
	else export excel using "`file'", sheet("`sheet'") sheetreplace firstrow(variables)

	restore
end


// *****************************************************************************
// mz_gap: raw gender gap of a numeric variable
// *****************************************************************************

capture program drop mz_gap
program define mz_gap
	syntax varname [if], W(varname) FILE(string) SHEET(string) [BY(varlist)]

	preserve

	* sample: men and women with valid values
	if `"`if'"' != "" keep `if'
	keep if !missing(`varlist') & !missing(`w') & inlist(gender, 1, 2)
	foreach b of local by {
		keep if !missing(`b')
	}
	if _N == 0 {
		di as error "mz_gap: no observations (sheet `sheet')"
		restore
		exit
	}

	* means by gender (unweighted and weighted)
	gen one = 1
	gen wx = `w' * `varlist'
	gen group_all = 1
	collapse (sum) N = one N_w = `w' wx (mean) mean = `varlist', by(group_all `by' gender)
	gen mean_w = wx / N_w
	drop wx

	* one row per group: men (1) and women (2) side by side
	reshape wide N N_w mean mean_w, i(group_all `by') j(gender)
	rename (N1 N2 mean1 mean2 N_w1 N_w2 mean_w1 mean_w2) (N_m N_f mean_m mean_f N_w_m N_w_f mean_w_m mean_w_f)

	* raw gaps
	gen gap = mean_m - mean_f
	gen gap_rel = 1 - mean_f / mean_m
	gen gap_w = mean_w_m - mean_w_f
	gen gap_rel_w = 1 - mean_w_f / mean_w_m
	gen variable = "`varlist'"
	drop group_all

	* show and export
	order variable `by' N_m N_f mean_m mean_f gap gap_rel N_w_m N_w_f mean_w_m mean_w_f gap_w gap_rel_w
	format mean_m mean_f gap mean_w_m mean_w_f gap_w %10.2f
	format gap_rel gap_rel_w %6.4f
	format N_w_m N_w_f %12.1f
	di _n as text "Table: `sheet' (gender gap in `varlist', weight `w')"
	list, noobs abbreviate(12)

	capture confirm file "`file'"
	if _rc != 0 export excel using "`file'", sheet("`sheet'") firstrow(variables)
	else export excel using "`file'", sheet("`sheet'") sheetreplace firstrow(variables)

	restore
end


// *****************************************************************************
// mz_readme: sheet that explains the columns
// *****************************************************************************

capture program drop mz_readme
program define mz_readme
	syntax, FILE(string)

	preserve
	clear
	set obs 16
	gen column = ""
	gen explanation = ""
	replace column = "gender" in 1
	replace explanation = "1 male, 2 female, 3 both (all persons)" in 1
	replace column = "N" in 2
	replace explanation = "unweighted number of observations in the cell" in 2
	replace column = "N_group" in 3
	replace explanation = "unweighted number of observations in the group (gender x by-group)" in 3
	replace column = "share" in 4
	replace explanation = "N / N_group, unweighted" in 4
	replace column = "N_w" in 5
	replace explanation = "sum of weights (in 1000 persons)" in 5
	replace column = "N_w_group" in 6
	replace explanation = "sum of weights in the group" in 6
	replace column = "share_w" in 7
	replace explanation = "N_w / N_w_group, weighted" in 7
	replace column = "code" in 8
	replace explanation = "numeric code of the category" in 8
	replace column = "mean_unw, sd_unw" in 9
	replace explanation = "unweighted mean and standard deviation" in 9
	replace column = "mean_w" in 10
	replace explanation = "weighted mean (mean of a 0/1 variable = share)" in 10
	replace column = "weights" in 11
	replace explanation = "EF952 (annual standard weight); ad hoc module 2018 variables (EF28xx): EF956" in 11
	replace column = "sample" in 12
	replace explanation = "persons in private households, age 18-64, employed (EF29 = 1)" in 12
	replace column = "self-employed" in 13
	replace explanation = "EF117 = 1 (without employees) or 2 (with employees)" in 13
	replace column = "negative codes" in 14
	replace explanation = "Entfaellt / not applicable: dropped from all tables" in 14
	replace column = "N_m, N_f, mean_m, mean_f" in 15
	replace explanation = "gap tables: N and mean of men / women (suffix _w: weighted)" in 15
	replace column = "gap, gap_rel" in 16
	replace explanation = "raw gender gap: mean_m - mean_f and 1 - mean_f / mean_m (suffix _w: weighted)" in 16

	capture confirm file "`file'"
	if _rc != 0 export excel using "`file'", sheet("readme") firstrow(variables)
	else export excel using "`file'", sheet("readme") sheetreplace firstrow(variables)

	restore
end
