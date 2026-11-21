# ==============================================================================
# Project:      Child Penalties
# File:         02_build_regional_data.R
# Created:      28 Oct 2026
# Last updated: 30 Oct 2026
# Author:       Amelie Grosenick
# ------------------------------------------------------------------------------
# Purpose:
#   Build ONE Excel file with all regional variables (Regionalstatistik +
#   Destatis Kita 2006) for every Gemeinde and every year 2000-2020.
#
# Output: <clean_dir>/regionaldaten_gemeinde_jahr.xlsx
#         (same data also as regionaldaten_gemeinde_jahr.rds for R)
#         <clean_dir>/gemeindecharakteristika.csv / .xlsx and kreis_2020.csv / .xlsx
#         (end of the file: control variables, aggregated to Kreise at status 2020;
#          these two csv files are the external data of the TPP pipeline, $extpfad)
#   Sheet "daten":
#     Row 1: source table of each column (e.g. "12411-02-03-4")
#     Row 2: short description of each column
#     Row 3: variable names
#     Row 4+: one row per Gemeinde and year
#     Columns: gemeindeschluessel | jahr | kreis | kreis_2020 | variables
#     Years without data in a table stay empty.
#     Missing tables get one empty column "<prefix>_FEHLT" as a flag.
#   Sheet "tabellen": one row per table: status (read / MISSING), years,
#     number of variables, how many Gemeinde-years got a value via which
#     step (see "How a table is attached")
#   Sheet "pruefung": Kreise/years for which a table has no value although the
#     table covers that year (e.g. Aachen city before 2009)
#
# Step by step:
#   PART 1  Base: every Gemeinde that existed on 31.12. of each year 2000-2020
#           (BBSR Umsteigeschluessel). Starting from this list makes sure no
#           Gemeinde is lost: all tables are attached TO this list.
#   PART 2  kreis (Kreis in that year) and kreis_2020 (Kreis at status 2020)
#   PART 3  Functions that read one table (Regionalstatistik / Destatis 2006)
#   PART 4  Function that attaches one table to the base
#   PART 5  List of all tables, read and attach them one by one
#   PART 6  Checks
#   PART 6b Keep only the variables marked with "x" in variablenliste.xlsx
#   PART 6c Attach the Hebesätze (Gemeinde level, always kept)
#   PART 7  Write the Excel file (piece by piece, the file is very large)
#
# How a table is attached (PART 4):
#   The Regionalstatistik tables are on Kreis level. Some tables report each
#   year on the territorial status of THAT year (e.g. population 12411: old
#   Kreise until the reform, new Kreise afterwards). Others report all years
#   on TODAY's status (e.g. GDP 82000: all years under the new Kreis).
#   And some tables count before the date of a reform (e.g. on 30.06.), so in
#   the year of the reform they still use the old Kreise.
#   Therefore:
#     1. Take the value of the Kreis the Gemeinde belonged to in that year.
#     2. If the table has no value for that Kreis and year, take the value of
#        the Kreis the Gemeinde belonged to one year earlier.
#     3. If still no value, take the value of kreis_2020 (the Kreis the
#        Gemeinde belongs to in 2020).
#     4. If there is still no value, the cell stays empty and the case is
#        listed in sheet "pruefung".
#
# Symbols in the Regionalstatistik tables:
#   "-"   = exactly zero -> 0, but only if the same row also has real
#           numbers. A row with only "-" stays empty (either the Kreis did
#           not exist in that year, or the breakdown was not reported, e.g.
#           SV-Beschaeftigte by degree in Mecklenburg-Vorpommern 2012)
#   "."   = unknown / secret, "..." = not yet available, "x" = not
#           meaningful, "/" = not reliable -> all empty
#
# Inputs:
#   Data/Regionaldaten/BBSR/umsteigeschluessel-ref-gemeinden-2000-2010.xlsx
#   Data/Regionaldaten/BBSR/umsteigeschluessel-ref-gemeinden-2010-2020.xlsx
#   Data/Regionaldaten/Regionalstatistik/<table code>.xlsx
#     or one file per year: <table code>_<year>.xlsx (e.g. the migration
#     tables 12711-..., which can only be downloaded year by year)
#   Data/Regionaldaten/Regionalstatistik/
#        Destatis_835209_Kita-Einrichtungen_Tagespflege_2006_bis_2018.xlsx
#   Data/Regionaldaten/variablenliste.xlsx (which variables to keep, PART 6b)
#   Data/Regionaldaten/Regionalstatistik/hebesätze.xlsx (PART 6c, made by
#        01_build_hebesaetze.R)
#
# Packages: readxl (read Excel), zip (pack the Excel file, see PART 7)
#   install once with: install.packages(c("readxl", "zip"))
# ==============================================================================

library(readxl, data.table)

# Folders: set in config.R
source("config.R")   # sets data_dir, clean_dir, fig_dir (copy config_template.R to config.R)

bbsr_dir  <- file.path(data_dir, "Regionaldaten", "BBSR")
regio_dir <- file.path(data_dir, "Regionaldaten", "Regionalstatistik")
out_file  <- file.path(clean_dir, "regionaldaten_gemeinde_jahr.xlsx")
dir.create(clean_dir, showWarnings = FALSE, recursive = TRUE)


# ------------------------------------------------------------------------------
# PART 1: Base list of Gemeinden per year (2000-2020)
# ------------------------------------------------------------------------------
# The BBSR Umsteigeschluessel has one sheet per year pair, e.g. "2000-2001".
# Each row links a Gemeinde on 31.12.2000 (column A) to a Gemeinde on
# 31.12.2001 (column I). Column D is the population share that moves from the
# old to the new Gemeinde (1 if nothing changed).
# => Column A of sheet "t-(t+1)" lists ALL Gemeinden that existed in year t.
# => Column I of sheet "2019-2020" lists ALL Gemeinden of 2020.

read_bbsr_sheet <- function(t) {
  # The years 2000-2009 are in one file, 2010-2019 in the other
  file <- if (t < 2010) {
    file.path(bbsr_dir, "umsteigeschluessel-ref-gemeinden-2000-2010.xlsx")
  } else {
    file.path(bbsr_dir, "umsteigeschluessel-ref-gemeinden-2010-2020.xlsx")
  }
  # Read the sheet without using the header (some sheets have 2 header rows)
  x <- read_excel(file, sheet = paste0(t, "-", t + 1), col_names = FALSE,
                  .name_repair = "minimal")
  # Keep only: A = old code, D = population share, I = new code
  x <- data.frame(code_old  = suppressWarnings(as.numeric(x[[1]])),
                  share_pop = suppressWarnings(as.numeric(x[[4]])),
                  code_new  = suppressWarnings(as.numeric(x[[9]])))
  # Header rows and empty rows become NA -> drop them
  x <- x[!is.na(x$code_old), ]
  x$year <- t
  x
}

# Read all 20 sheets (2000-2001 ... 2019-2020) and put them below each other
links <- do.call(rbind, lapply(2000:2019, read_bbsr_sheet))

# Base: one row per Gemeinde and year
# - years 2000-2019: the old codes (column A) of each sheet
# - year 2020: the new codes (column I) of the sheet 2019-2020
base <- rbind(
  data.frame(gemeinde = links$code_old, jahr = links$year),
  data.frame(gemeinde = links$code_new[links$year == 2019], jahr = 2020)
)
# A Gemeinde that was split appears several times in a sheet -> keep it once
base <- unique(base)


# ------------------------------------------------------------------------------
# PART 2: kreis (in that year) and kreis_2020
# ------------------------------------------------------------------------------
# The Gemeinde code (AGS) has 8 digits: 2 Land, 1 Regierungsbezirk, 2 Kreis,
# 3 Gemeinde. The Kreis code = first 5 digits = code divided by 1000.
base$kreis <- base$gemeinde %/% 1000

# kreis_2020: in which Kreis (status 2020) does this Gemeinde lie?
# We follow each Gemeinde forward year by year until 2020. If a Gemeinde was
# split, we follow the part that got the largest population share.
# (Same rule as in regional_crosswalk.do.)

# Step a: for each sheet keep only the main successor of each old Gemeinde
links <- links[order(links$year, links$code_old, -links$share_pop), ]
main  <- links[!duplicated(links[, c("year", "code_old")]), ]

# Step b: go backwards from 2020 to 2000.
# map_next[code] = Gemeinde code in 2020 for a code of the following year.
# For 2020 every code maps to itself.
codes_2020 <- unique(base$gemeinde[base$jahr == 2020])
map_next   <- setNames(codes_2020, codes_2020)
base$gemeinde_2020 <- NA
base$gemeinde_2020[base$jahr == 2020] <- base$gemeinde[base$jahr == 2020]
for (t in 2019:2000) {
  m <- main[main$year == t, ]
  # code in year t -> main successor in t+1 -> code in 2020
  map_t <- setNames(map_next[as.character(m$code_new)], m$code_old)
  rows  <- base$jahr == t
  base$gemeinde_2020[rows] <- map_t[as.character(base$gemeinde[rows])]
  map_next <- map_t
}
base$kreis_2020 <- base$gemeinde_2020 %/% 1000

# Check: every Gemeinde found its way to 2020 (no missing kreis_2020)
stopifnot(!any(is.na(base$kreis_2020)))

# kreis_vorjahr (helper, not in the output): the Kreis the Gemeinde belonged
# to one year earlier. Needed because some tables count before the date of a
# reform (e.g. on 30.06.) and therefore still use the old Kreise in the year
# of the reform. For a new Gemeinde we take its main predecessor (the old
# Gemeinde that gave it the largest population share).
pred <- links[order(links$year, links$code_new, -links$share_pop), ]
pred <- pred[!duplicated(pred[, c("year", "code_new")]), ]
# The sheet of year t-1 links codes of t-1 (old) to codes of t (new)
m <- match(paste(base$gemeinde, base$jahr - 1),
           paste(pred$code_new, pred$year))
base$kreis_vorjahr <- pred$code_old[m] %/% 1000

# Codes as text with 8 (Gemeinde) and 5 (Kreis) digits incl. leading zero,
# e.g. Flensburg = "01001000", Kreis = "01001" (same format as in the tables)
base$gemeindeschluessel <- sprintf("%08.0f", base$gemeinde)
base$kreis      <- sprintf("%05.0f", base$kreis)
base$kreis_2020 <- sprintf("%05.0f", base$kreis_2020)
base$kreis_vorjahr <- ifelse(is.na(base$kreis_vorjahr), NA,
                             sprintf("%05.0f", base$kreis_vorjahr))

# Keep and order the base columns, sort by Gemeinde and year
base <- base[order(base$gemeindeschluessel, base$jahr),
             c("gemeindeschluessel", "jahr", "kreis", "kreis_2020",
               "kreis_vorjahr")]
rownames(base) <- NULL

# Check 1: every Gemeinde has exactly one row per year
stopifnot(!any(duplicated(base[, c("gemeindeschluessel", "jahr")])))
# Check 2: all kreis_2020 codes are real Kreise of 2020
stopifnot(all(base$kreis_2020 %in% base$kreis[base$jahr == 2020]))

# Remember the number of rows: it must not change when tables are attached
n_base <- nrow(base)

# Show number of Gemeinden and Kreise per year (plausibility check)
cat("\nGemeinden and Kreise per year:\n")
print(data.frame(
  jahr        = 2000:2020,
  n_gemeinden = as.vector(table(base$jahr)),
  n_kreise    = tapply(base$kreis, base$jahr, function(x) length(unique(x)))
), row.names = FALSE)


# ------------------------------------------------------------------------------
# PART 3: Functions that read one table
# ------------------------------------------------------------------------------

# Helper: fill missing values with the last value above (like "fill down")
fill_down <- function(v) {
  idx <- cumsum(!is.na(v))
  c(NA, v[!is.na(v)])[idx + 1]
}

# Read one Regionalstatistik table (all tables have the same structure):
#   - some title rows (only column 1 filled)
#   - 1 to 4 header rows (column labels, last row = unit, e.g. "Anzahl")
#   - then for each year: one row with only the year/date, e.g. "31.12.2020",
#     followed by one row per region: code | name | (category) | values.
#     Some tables have an extra category column (e.g. age groups): then a
#     region has several rows, the code only stands in the first one.
#   - footnotes at the end, starting with a line "______"
# Some tables can only be downloaded one year at a time (one file per year,
# e.g. "12711-01-03-4_2002.xlsx"). These files have NO year rows, the year is
# only in the title ("Jahr: 2002"). For them the year is given as argument
# "year" and the data start with the row of Germany ("DG").
# Returns a list with
#   data: one row per Kreis and year, one column per variable
#   desc: short description of each variable
read_regio <- function(file, prefix, year = NULL) {

  # 1. Read everything as text (keeps symbols like "-" and ".")
  x <- as.data.frame(read_excel(file, col_names = FALSE, col_types = "text",
                                .name_repair = "minimal"))
  names(x) <- paste0("c", seq_len(ncol(x)))
  x$c1 <- trimws(x$c1)

  # 2. Cut the footnotes (everything from the first "____" line on)
  foot <- which(startsWith(x$c1, "___"))
  if (length(foot) > 0) x <- x[seq_len(foot[1] - 1), ]

  # 3. Year rows: column 1 is a year or date, all other columns empty
  if (is.null(year)) {
    others_empty <- rowSums(!is.na(x[, -1, drop = FALSE])) == 0
    is_year <- grepl("^([0-9]{2}\\.[0-9]{2}\\.)?[0-9]{4}$", x$c1) &
      others_empty
    first_year <- which(is_year)[1]
  } else {
    # Yearly file: no year rows. We treat the row before "DG" like the
    # (first) year row, so that the rest of the function works the same way.
    is_year    <- rep(FALSE, nrow(x))
    first_year <- which(x$c1 == "DG")[1] - 1
  }

  # 4. Header rows: first row with an entry beyond column 2, up to the row
  #    before the first year row (yearly file: up to the row before "DG")
  has_cols   <- rowSums(!is.na(x[, 3:ncol(x), drop = FALSE])) > 0
  head_start <- which(has_cols)[1]
  head_end   <- if (is.null(year)) first_year - 1 else first_year
  header     <- as.matrix(x[head_start:head_end, , drop = FALSE])

  # 5. Data rows: everything after the first year row
  x$jahr <- NA
  x$jahr[is_year] <- as.integer(substr(x$c1[is_year],
                                       nchar(x$c1[is_year]) - 3, 100))
  x$jahr <- fill_down(x$jahr)
  if (!is.null(year)) x$jahr <- as.integer(year)
  x$code <- ifelse(is_year, NA, x$c1)
  dat <- x[seq_len(nrow(x)) > first_year & !is_year, ]
  # Rows of a category table without code belong to the region above
  dat$code <- fill_down(dat$code)

  # 6. Is column 3 a category (text like "unter 3 Jahre") or a value?
  symbols <- c("-", ".", "...", "x", "/")
  c3      <- dat$c3[!is.na(dat$c3)]
  has_cat <- any(is.na(suppressWarnings(as.numeric(c3))) & !(c3 %in% symbols))
  first_val <- if (has_cat) 4 else 3
  dat$cat   <- if (has_cat) trimws(dat$c3) else ""

  # Value columns: from first_val on, drop columns that are completely empty
  val_cols <- paste0("c", first_val:(ncol(header)))
  val_cols <- val_cols[colSums(!is.na(dat[, val_cols, drop = FALSE])) > 0]

  # 7. Keep only Kreise: 5-digit codes, plus Hamburg ("02") and Berlin
  #    ("11"), which are Land and Kreis at the same time
  dat <- dat[grepl("^[0-9]{5}$", dat$code) | dat$code %in% c("02", "11"), ]
  dat$kreis <- dat$code
  dat$kreis[dat$code == "02"] <- "02000"
  dat$kreis[dat$code == "11"] <- "11000"
  dat$key <- paste(dat$kreis, dat$jahr)

  # 8. Text -> numbers. A Kreis "has data" in a year if at least one of its
  #    values is a number. Only then "-" means 0.
  for (v in val_cols) dat[[paste0(v, "_num")]] <-
    suppressWarnings(as.numeric(dat[[v]]))
  num_cols <- paste0(val_cols, "_num")
  row_has_number <- rowSums(!is.na(dat[, num_cols, drop = FALSE])) > 0
  key_has_data   <- tapply(row_has_number, dat$key, any)
  keep <- key_has_data[dat$key]
  dat  <- dat[keep, ]
  row_has_number <- row_has_number[keep]
  # "-" -> 0, but only in rows that also contain real numbers. A row with
  # only "-" (e.g. a breakdown that was not reported in that year) stays
  # empty instead of becoming a row of zeros.
  for (v in val_cols) {
    is_dash <- dat[[v]] %in% "-" & row_has_number
    dat[[paste0(v, "_num")]][is_dash] <- 0
  }

  # 9. Short description of each value column from the header rows.
  #    Header cells that were merged in Excel are empty except the first one,
  #    so we fill them to the right - but only if ALL cells above are empty
  #    too (otherwise a new block starts and the label must not spill over).
  filled <- header
  for (r in seq_len(nrow(header))) {
    for (j in seq_len(ncol(header))[-(1:first_val)]) {
      above_continues <- r == 1 || all(is.na(header[1:(r - 1), j]))
      if (is.na(header[r, j]) && above_continues) {
        filled[r, j] <- filled[r, j - 1]
      }
    }
  }
  col_desc <- sapply(val_cols, function(v) {
    labels <- gsub("\\s+", " ", filled[, v])        # remove line breaks
    labels <- labels[!is.na(labels)]
    # drop a label only if it repeats the label directly above
    labels <- labels[c(TRUE, labels[-1] != labels[-length(labels)])]
    paste(labels, collapse = " | ")
  })

  # 10. Wide format: one row per Kreis and year, one column per
  #     (category x value column). Variable names: prefix_01, prefix_02, ...
  keys <- unique(dat$key)
  out  <- data.frame(kreis = sub(" .*", "", keys),
                     jahr  = as.integer(sub(".* ", "", keys)))
  desc <- character(0)
  for (k in unique(dat$cat)) {
    sub_k <- dat[dat$cat == k, ]
    m     <- match(keys, sub_k$key)
    for (v in val_cols) {
      name <- sprintf("%s_%02d", prefix, length(desc) + 1)
      out[[name]] <- sub_k[[paste0(v, "_num")]][m]
      desc[name]  <- if (k == "") col_desc[v] else
        paste0(k, " | ", col_desc[v])
    }
  }
  list(data = out, desc = desc)
}

# ------------------------------------------------------------------------------
# Destatis Kita file (Sonderauswertung, one sheet per year 2006-2018)
# ------------------------------------------------------------------------------
# All sheets of the Destatis file are read. The
# sheets have 5 different layouts. Each layout is first read with its own
# column names (only used inside this part):
#   2006_Anhang_A3          -> kita06_01 ... (no Kreis codes, see below)
#   2007_Anhang_A7          -> kita07_01 ... (no Kreis codes, see below)
#   2008_Anhang_A7          -> kita08_01 ...
#   2009_Anhang_A5          -> kita09_01 ...
#   2010-2018 "..._Anhang_A1" (children under 3)  -> kita_u3_01 ...
#   2010-2018 "..._Anhang_A2" (children 3 to 6)   -> kita_36_01 ...
# The number in the variable name is the column number printed in the sheet
# (row "Schlüsselnr. | Name | 1 | 2 | 3 ..."). At the end, the same
# characteristic from all layouts is put into ONE variable (dk_...), so that
# each variable has values for all years (see read_destatis_all).

# Helper: Kreis name in a simple form for matching (lower case, "ß" -> "ss",
# single spaces, no footnote numbers like "2)")
norm_name <- function(s) {
  s <- tolower(gsub("\\s+", " ", trimws(s)))
  s <- gsub("ß", "ss", s)
  trimws(gsub("\\s*[0-9]\\)$", "", s))
}

# Helper: names of the Laender as search pattern ("." = umlaut, so that it
# works on every computer regardless of the text encoding)
laender_pattern <- paste0("^(", paste(c(
  "Schleswig-Holstein", "Hamburg", "Niedersachsen", "Bremen",
  "Nordrhein-Westfalen", "Hessen", "Rheinland-Pfalz", "Baden-W.rttemberg",
  "Bayern", "Saarland", "Berlin", "Brandenburg", "Mecklenburg-Vorpommern",
  "Sachsen", "Sachsen-Anhalt", "Th.ringen"), collapse = "|"), ")$")

# Helper: read one sheet as a text matrix (empty cells = NA)
read_sheet_text <- function(file, sheet) {
  x <- as.matrix(as.data.frame(read_excel(file, sheet = sheet,
    col_names = FALSE, col_types = "text", .name_repair = "minimal")))
  x <- trimws(x)
  x[x == ""] <- NA
  x
}

# Short descriptions of the columns of each layout (written by hand, because
# the merged header cells of the sheets are not regular enough to read them
# automatically). Numbers = column numbers printed in the sheet.
# "betreut" = in Kindertagesbetreuung (Kindertageseinrichtung or public
# Kindertagespflege), "ganztags" = more than 7 hours per day.
desc_0708 <- c(
  "Bevölkerung insgesamt am 31.12. des Vorjahres",
  "Kinder unter 6 Jahren (Anzahl)",
  "Kinder unter 3 Jahren (Anzahl)",
  "Kinder 3 bis unter 6 Jahren (Anzahl)",
  "Betreute Kinder unter 3 Jahren (Anzahl)",
  "Betreuungsquote unter 3 Jahren (%)",
  "Betreute Kinder unter 3 Jahren, ganztags (Anzahl)",
  "Ganztagsquote unter 3 Jahren (% aller Kinder unter 3)",
  "Betreute Kinder 3 bis unter 6 Jahren (Anzahl)",
  "Betreuungsquote 3 bis unter 6 Jahren (%)",
  "Betreute Kinder 3 bis unter 6 Jahren, ganztags (Anzahl)",
  "Ganztagsquote 3 bis unter 6 Jahren (% aller Kinder 3 bis unter 6)")
desc_09 <- c(
  "Bevölkerung insgesamt am 31.12.2008",
  "Kinder unter 6 Jahren (Anzahl)",
  "Kinder unter 3 Jahren (Anzahl)",
  "Kinder 3 bis unter 6 Jahren (Anzahl)",
  "Betreute Kinder unter 6 Jahren insgesamt (Anzahl)",
  "Betreute Kinder unter 6, mit erhöhtem Förderbedarf (SGB VIII/XII) (Anzahl)",
  "Betreute Kinder unter 6, mind. ein Elternteil ausländischer Herkunft (Anzahl)",
  "Betreute Kinder unter 3 Jahren (Anzahl)",
  "Betreuungsquote unter 3 Jahren (%)",
  "Betreute Kinder unter 3 Jahren, ganztags (Anzahl)",
  "Ganztagsquote unter 3 Jahren (%)",
  "Betreute Kinder 3 bis unter 6 Jahren (Anzahl)",
  "Betreuungsquote 3 bis unter 6 Jahren (%)",
  "Betreute Kinder 3 bis unter 6 Jahren, ganztags (Anzahl)",
  "Ganztagsquote 3 bis unter 6 Jahren (%)")
desc_u3 <- c(
  "Betreute Kinder unter 3 Jahren insgesamt (Anzahl)",
  "Betreute Kinder unter 3, mind. ein Elternteil ausländischer Herkunft (Anzahl)",
  "Betreute Kinder unter 3, mind. ein Elternteil ausländischer Herkunft (%)",
  "Betreuungsquote unter 3 Jahren (%)",
  "Betreute Kinder 0 bis unter 1 Jahr (Anzahl)",
  "Betreuungsquote 0 bis unter 1 Jahr (%)",
  "Betreute Kinder 1 bis unter 2 Jahre (Anzahl)",
  "Betreuungsquote 1 bis unter 2 Jahre (%)",
  "Betreute Kinder 2 bis unter 3 Jahre (Anzahl)",
  "Betreuungsquote 2 bis unter 3 Jahre (%)",
  "Betreute Kinder unter 3 Jahren, ganztags (Anzahl)",
  "Ganztagsquote unter 3 Jahren (%)")
desc_36 <- c(
  "Betreute Kinder 3 bis unter 6 Jahren insgesamt (Anzahl)",
  "Betreute Kinder 3 bis unter 6, mind. ein Elternteil ausländischer Herkunft (Anzahl)",
  "Betreute Kinder 3 bis unter 6, mind. ein Elternteil ausländischer Herkunft (%)",
  "Betreuungsquote 3 bis unter 6 Jahren (%)",
  "Betreute Kinder 3 bis unter 6 Jahren, ganztags (Anzahl)",
  "Ganztagsquote 3 bis unter 6 Jahren (%)")

# 2006 (sheet "2006_Anhang_A3"): NO Kreis codes, only names. The rows are in
# the official order of the Kreise, so we assign the codes by position: the
# 1st Kreis row gets the 1st Kreis code of 2006, and so on. Afterwards we
# check a few names. Also returns the names with their codes, which are
# used to find the codes for 2007.
read_destatis_2006 <- function(file, kreise_2006) {
  x <- as.data.frame(read_excel(file, sheet = "2006_Anhang_A3",
                                col_names = FALSE, col_types = "text",
                                .name_repair = "minimal"))
  names(x) <- paste0("c", seq_len(ncol(x)))
  # Data rows: a name in column 1 and a number in column 2
  x <- x[!is.na(x$c1) & !is.na(suppressWarnings(as.numeric(x$c2))), ]
  x$c1 <- trimws(x$c1)
  # Land of each row (from the Land rows above), then drop the Land rows
  # and the total for Germany
  is_land <- grepl(laender_pattern, x$c1)
  x$land  <- fill_down(ifelse(is_land, x$c1, NA))
  x <- x[!is_land & x$c1 != "Deutschland", ]

  # Check: as many Kreis rows as Kreise in 2006
  if (nrow(x) != length(kreise_2006)) {
    stop("Destatis 2006: number of Kreise does not match - check the sheet")
  }
  x$kreis <- sort(kreise_2006)
  # Check a few names against their codes (incl. Aachen city, which is
  # missing in the Regionalstatistik)
  stopifnot(startsWith(x$c1[x$kreis == "01001"], "Flensburg"),
            startsWith(x$c1[x$kreis == "05313"], "Aachen, Stadt"),
            startsWith(x$c1[x$kreis == "09464"], "Hof"),
            startsWith(x$c1[x$kreis == "11000"], "Berlin"),
            startsWith(x$c1[x$kreis == "16077"], "Altenburger Land"))

  # Columns of the sheet: B population, C children under 6, D under 3,
  # E 3-6, F/G children in day care under 3 / 3-6, H/I care rate (%)
  out <- data.frame(kreis = x$kreis, jahr = 2006L)
  vars <- c(kita06_01 = "c2", kita06_02 = "c3", kita06_03 = "c4",
            kita06_04 = "c5", kita06_05 = "c6", kita06_06 = "c7",
            kita06_07 = "c8", kita06_08 = "c9")
  for (v in names(vars)) out[[v]] <- as.numeric(x[[vars[v]]])
  desc <- c(
    kita06_01 = "Bevölkerung insgesamt am 31.12.2005",
    kita06_02 = "Kinder unter 6 Jahren (Anzahl)",
    kita06_03 = "Kinder unter 3 Jahren (Anzahl)",
    kita06_04 = "Kinder 3 bis unter 6 Jahren (Anzahl)",
    kita06_05 = "Kinder in Kindertagesbetreuung unter 3 Jahren (Anzahl)",
    kita06_06 = "Kinder in Kindertagesbetreuung 3 bis unter 6 Jahren (Anzahl)",
    kita06_07 = "Betreuungsquote unter 3 Jahren (%)",
    kita06_08 = "Betreuungsquote 3 bis unter 6 Jahren (%)")
  names_2006 <- data.frame(land = x$land, name = norm_name(x$c1),
                           kreis = x$kreis)
  list(data = out, desc = desc, names = names_2006)
}

# 2007 (sheet "2007_Anhang_A7"): also NO Kreis codes, and the Kreise are NOT
# in the official order. The Kreise of 2007 (counted on 15.03.2007) are the
# same as in 2006, so we find the code via the name (and Land) of 2006.
read_destatis_2007 <- function(file, names_2006) {
  x <- read_sheet_text(file, "2007_Anhang_A7")
  # Row with the column numbers 1, 2, 3, ... (in columns 2, 3, ...)
  num_row  <- which(x[, 2] %in% "1" & x[, 3] %in% "2")[1]
  nums     <- suppressWarnings(as.integer(x[num_row, ]))
  val_cols <- which(!is.na(nums))
  stopifnot(length(val_cols) == length(desc_0708))

  # Data rows: name in column 1 and a number in column 2
  rows <- which(seq_len(nrow(x)) > num_row & !is.na(x[, 1]) &
                  !is.na(suppressWarnings(as.numeric(x[, 2]))))
  x <- x[rows, , drop = FALSE]
  is_land <- grepl(laender_pattern, x[, 1])
  land    <- fill_down(ifelse(is_land, x[, 1], NA))
  # Berlin has no own Kreis row in 2007: its Land row is the Kreis
  is_kreis <- !is_land | x[, 1] == "Berlin"
  name <- ifelse(x[, 1] == "Berlin", "berlin, stadt", norm_name(x[, 1]))
  # Drop the totals (Deutschland, Früheres Bundesgebiet, Neue Länder)
  is_total <- grepl("^(Deutschland|Fr.heres Bundesgebiet|Neue L.nder)", x[, 1])
  keep <- is_kreis & !is_total & !is.na(land)
  m <- match(paste(land[keep], name[keep]),
             paste(names_2006$land, names_2006$name))
  if (any(is.na(m))) {
    stop("Destatis 2007: no code found for: ",
         paste(x[keep, 1][is.na(m)], collapse = ", "))
  }
  out <- data.frame(kreis = names_2006$kreis[m], jahr = 2007L)
  for (k in seq_along(val_cols)) {
    out[[sprintf("kita07_%02d", nums[val_cols[k]])]] <-
      suppressWarnings(as.numeric(x[keep, val_cols[k]]))
  }
  # Berlin appears twice in 2007 (same values): keep it once
  out  <- out[!duplicated(out$kreis), ]
  desc <- setNames(desc_0708, names(out)[-(1:2)])
  list(data = out, desc = desc)
}

# 2008-2018: sheets WITH Kreis codes, split into a 2-digit Land code and a
# 3-digit Kreis code (e.g. "08" and "111" -> Kreis 08111). Hamburg ("02") and
# Berlin ("11") only have the Land code.
read_destatis_coded <- function(file, sheet, prefix, year, desc) {
  x <- read_sheet_text(file, sheet)
  # Row with "Schlüsselnr." and the column numbers 1, 2, 3, ...
  is_key  <- matrix(grepl("^Schl.ssel", x), nrow(x))
  num_row <- which(rowSums(is_key) > 0)[1]
  key_col <- which(is_key[num_row, ])[1]
  nums     <- suppressWarnings(as.integer(x[num_row, ]))
  val_cols <- which(!is.na(nums))
  stopifnot(length(val_cols) == length(desc))   # layout as expected?

  # Kreis code from the two code columns
  land <- x[, key_col]
  kr   <- x[, key_col + 1]
  kreis <- ifelse(grepl("^[0-9]{2}$", land) & grepl("^[0-9]{3}$", kr),
                  paste0(land, kr),
                  ifelse(land %in% c("02", "11") & is.na(kr),
                         paste0(land, "000"), NA))
  rows <- which(!is.na(kreis) & seq_len(nrow(x)) > num_row)
  out <- data.frame(kreis = kreis[rows], jahr = as.integer(year))
  for (k in seq_along(val_cols)) {
    out[[sprintf("%s_%02d", prefix, nums[val_cols[k]])]] <-
      suppressWarnings(as.numeric(x[rows, val_cols[k]]))
  }
  # Berlin appears twice in 2008 ("11" and "11 000"): keep it once
  out <- out[!duplicated(out$kreis), ]
  desc <- setNames(desc, names(out)[-(1:2)])
  list(data = out, desc = desc)
}

# Read all sheets and put them together: one row per Kreis and year
read_destatis_all <- function(file, kreise_2006) {
  d06 <- read_destatis_2006(file, kreise_2006)
  d07 <- read_destatis_2007(file, d06$names)
  d08 <- read_destatis_coded(file, "2008_Anhang_A7", "kita08", 2008, desc_0708)
  d09 <- read_destatis_coded(file, "2009_Anhang_A5", "kita09", 2009, desc_09)
  u3  <- lapply(2010:2018, function(y)
    read_destatis_coded(file, paste0(y, "_Anhang_A1"), "kita_u3", y, desc_u3))
  k36 <- lapply(2010:2018, function(y)
    read_destatis_coded(file, paste0(y, "_Anhang_A2"), "kita_36", y, desc_36))
  # Same layout in all years 2010-2018: put the years below each other
  u3_data  <- do.call(rbind, lapply(u3,  `[[`, "data"))
  k36_data <- do.call(rbind, lapply(k36, `[[`, "data"))
  # Combine all layouts (each layout only has values in its own years)
  parts <- list(d06$data, d07$data, d08$data, d09$data, u3_data, k36_data)
  data  <- Reduce(function(a, b) merge(a, b, by = c("kreis", "jahr"),
                                       all = TRUE), parts)

  # One column per characteristic for ALL years.
  # The same characteristic has a different column in each layout (e.g.
  # "betreute Kinder unter 3" = kita06_05 in 2006, kita07_05 in 2007, ...,
  # kita_u3_01 in 2010-2018). Each row (Kreis x year) has a value in only
  # one of these columns, so we simply take the one that is not empty.
  harm <- list(
    dk_bev_u3  = c("kita06_03", "kita07_03", "kita08_03", "kita09_03"),
    dk_bev_36  = c("kita06_04", "kita07_04", "kita08_04", "kita09_04"),
    dk_u3      = c("kita06_05", "kita07_05", "kita08_05", "kita09_08", "kita_u3_01"),
    dk_u3_q    = c("kita06_07", "kita07_06", "kita08_06", "kita09_09", "kita_u3_04"),
    dk_36      = c("kita06_06", "kita07_09", "kita08_09", "kita09_12", "kita_36_01"),
    dk_36_q    = c("kita06_08", "kita07_10", "kita08_10", "kita09_13", "kita_36_04"),
    dk_u3_gt   = c("kita07_07", "kita08_07", "kita09_10", "kita_u3_11"),
    dk_u3_gtq  = c("kita07_08", "kita08_08", "kita09_11", "kita_u3_12"),
    dk_36_gt   = c("kita07_11", "kita08_11", "kita09_14", "kita_36_05"),
    dk_36_gtq  = c("kita07_12", "kita08_12", "kita09_15", "kita_36_06"),
    dk_u3_aus  = "kita_u3_02",
    dk_u3_ausq = "kita_u3_03",
    dk_36_aus  = "kita_36_02",
    dk_36_ausq = "kita_36_03",
    dk_u1      = "kita_u3_05",
    dk_u1_q    = "kita_u3_06",
    dk_12      = "kita_u3_07",
    dk_12_q    = "kita_u3_08",
    dk_23      = "kita_u3_09",
    dk_23_q    = "kita_u3_10")
  desc <- c(
    dk_bev_u3  = "Kinder unter 3 Jahren (Bevölkerung, Anzahl) [2006-2009]",
    dk_bev_36  = "Kinder 3 bis unter 6 Jahren (Bevölkerung, Anzahl) [2006-2009]",
    dk_u3      = "Betreute Kinder unter 3 Jahren (Anzahl) [2006-2018]",
    dk_u3_q    = "Betreuungsquote unter 3 Jahren (%) [2006-2018]",
    dk_36      = "Betreute Kinder 3 bis unter 6 Jahren (Anzahl) [2006-2018]",
    dk_36_q    = "Betreuungsquote 3 bis unter 6 Jahren (%) [2006-2018]",
    dk_u3_gt   = "Betreute Kinder unter 3, ganztags >7 Std. (Anzahl) [2007-2018]",
    dk_u3_gtq  = "Ganztagsquote unter 3 Jahren (% aller Kinder u3) [2007-2018]",
    dk_36_gt   = "Betreute Kinder 3 bis unter 6, ganztags >7 Std. (Anzahl) [2007-2018]",
    dk_36_gtq  = "Ganztagsquote 3 bis unter 6 Jahren (% aller Kinder 3-6) [2007-2018]",
    dk_u3_aus  = "Betreute Kinder unter 3, mind. ein Elternteil ausländ. Herkunft (Anzahl) [2010-2018]",
    dk_u3_ausq = "Betreute Kinder unter 3, mind. ein Elternteil ausländ. Herkunft (%) [2010-2018]",
    dk_36_aus  = "Betreute Kinder 3-6, mind. ein Elternteil ausländ. Herkunft (Anzahl) [2010-2018]",
    dk_36_ausq = "Betreute Kinder 3-6, mind. ein Elternteil ausländ. Herkunft (%) [2010-2018]",
    dk_u1      = "Betreute Kinder 0 bis unter 1 Jahr (Anzahl) [2010-2018]",
    dk_u1_q    = "Betreuungsquote 0 bis unter 1 Jahr (%) [2010-2018]",
    dk_12      = "Betreute Kinder 1 bis unter 2 Jahre (Anzahl) [2010-2018]",
    dk_12_q    = "Betreuungsquote 1 bis unter 2 Jahre (%) [2010-2018]",
    dk_23      = "Betreute Kinder 2 bis unter 3 Jahre (Anzahl) [2010-2018]",
    dk_23_q    = "Betreuungsquote 2 bis unter 3 Jahre (%) [2010-2018]")

  out <- data[, c("kreis", "jahr")]
  for (v in names(harm)) {
    cols <- harm[[v]]
    # Check: per row at most one of the columns has a value
    stopifnot(all(rowSums(!is.na(data[, cols, drop = FALSE])) <= 1))
    # Take the first non-empty value of the columns
    out[[v]] <- Reduce(function(a, b) ifelse(is.na(a), b, a),
                       data[, cols, drop = FALSE])
  }
  list(data = out, desc = desc)
}


# ------------------------------------------------------------------------------
# PART 4: Function that attaches one table to the base
# ------------------------------------------------------------------------------
# Rule (see header): first the Kreis of that year, then the Kreis of the
# year before, then kreis_2020.
attach_table <- function(base, tab) {
  vars <- setdiff(names(tab), c("kreis", "jahr"))
  tab_key <- paste(tab$kreis, tab$jahr)

  # 1. Kreis of that year
  m <- match(paste(base$kreis, base$jahr), tab_key)
  n_kreis <- sum(!is.na(m))
  # 2. If no value: Kreis of the year before (table counted before a reform)
  m_vj <- match(paste(base$kreis_vorjahr, base$jahr), tab_key)
  use_vj <- is.na(m) & !is.na(m_vj)
  m[use_vj] <- m_vj[use_vj]
  # 3. If still no value: Kreis of 2020 (table on today's territorial status)
  m_2020 <- match(paste(base$kreis_2020, base$jahr), tab_key)
  use_2020 <- is.na(m) & !is.na(m_2020)
  m[use_2020] <- m_2020[use_2020]

  # Copy the values (rows without match get NA = empty cell)
  base[vars] <- tab[m, vars]

  # 4. Gemeinde-years without value in years the table covers
  missing <- is.na(m) & base$jahr %in% tab$jahr
  list(base = base,
       n_kreis = n_kreis, n_vorjahr = sum(use_vj), n_2020 = sum(use_2020),
       n_missing = sum(missing),
       missing = base[missing, c("kreis", "jahr")])
}


# ------------------------------------------------------------------------------
# PART 5: List of all tables, read and attach them one by one
# ------------------------------------------------------------------------------
# One row per table: code, file name, short prefix for the variable names
# (max. 12 characters incl. number) and title.
tables <- data.frame(rbind(
  c("11111-01-01-4", "flaeche",  "Gebietsfläche in qkm"),
  c("12411-02-03-4", "bev",      "Bevölkerung nach Geschlecht und Altersgruppen (17)"),
  c("12612-93-01-4", "geb",      "Lebendgeborene nach Alter der Mütter"),
  c("12711-01-03-4", "wan_gem",  "Zu- und Fortzüge (über Gemeindegrenzen) nach Geschlecht und Altersgruppen"),
  c("12711-04-02-4", "wan_kr",   "Zu- und Fortzüge (über Kreisgrenzen) nach Geschlecht und Altersgruppen"),
  # employees at place of residence (Wohnort)
  c("13111-04-02-4", "svb_umf",  "SV-Beschäftigte am Wohnort nach Geschlecht, Nationalität und Beschäftigungsumfang"),
  c("13111-12-03-4", "svb_abs",  "SV-Beschäftigte am Wohnort nach Geschlecht, Nationalität und Ausbildungsabschluss"),
  c("13211-02-05-4", "alo",      "Arbeitslose nach ausgewählten Personengruppen, Arbeitslosenquoten"),
  c("13312-01-05-4", "etw",      "Erwerbstätige nach Wirtschaftsbereichen"),
  c("13312-02-03-4", "arbn",     "Arbeitnehmer nach Wirtschaftsbereichen"),
  c("13312-03-01-4", "selbst",   "Selbstständige einschl. mithelfender Familienangehöriger nach Wirtschaftsbereichen"),
  c("14111-01-04-4", "btw",      "Bundestagswahlen: Wahlberechtigte, Wahlbeteiligung, Zweitstimmen"),
  c("21111-02-06-4", "schule",   "Absolvierende/Abgehende allgemeinbildender Schulen nach Geschlecht und Abschlussarten"),
  c("22541-01-01-4", "kita_hist", "Kinderbetreuung: Einrichtungen, genehmigte Plätze, tätige Personen (bis 2002)"),
  c("22543-01-01-4", "kita_a",   "Betreute Kinder nach Art der Kindertagesbetreuung (2007-2010)"),
  c("22543-01-02-4", "kita_b",   "Betreute Kinder nach Art der Kindertagesbetreuung (ab 2011)"),
  c("22543-02-02-4", "kita_pers", "Kita-Personal nach Altersgruppen und Kindertagespflegepersonen"),
  c("52111-02-01-4", "nl",       "Niederlassungen nach Wirtschaftsabschnitten (WZ 2008)"),
  c("52311-01-04-4", "gew",      "Gewerbeanmeldungen, -abmeldungen"),
  c("71327-01-04-4", "schuld_a", "Schulden der Gemeinden und Gemeindeverbände (bis 2009)"),
  c("71327-01-05-4", "schuld_b", "Schulden der Gemeinden und Gemeindeverbände (ab 2010)"),
  c("71517-01-03-4", "einn",     "Bruttoeinnahmen der Gemeinden"),
  c("71517-02-03-4", "ausg",     "Bruttoausgaben der Gemeinden"),
  c("71231-01-02-4", "realst",   "Realsteuervergleich: Istaufkommen, Grundbeträge, Hebesätze, Gemeindeanteile Einkommen-/Umsatzsteuer, Gewerbesteuer"),
  c("74111-01-05-4", "oed",      "Beschäftigte des öffentlichen Dienstes (Bund, Länder, Gemeinden) nach Umfang, Dienstverhältnis und Geschlecht"),
  c("74111-05-01-4", "oed_gem",  "Vollzeitäquivalent der Beschäftigten der Gemeinden/GV nach Dienstverhältnis und Geschlecht"),
  c("82000-01-01-4", "bip",      "Bruttoinlandsprodukt"),
  c("Destatis_835209", "dk", "Destatis Sonderauswertung: Kinder in Kindertagesbetreuung 2006-2018 (alle Blätter)")
), stringsAsFactors = FALSE)
names(tables) <- c("code", "prefix", "titel")
tables$datei <- ifelse(
  tables$code == "Destatis_835209",
  "Destatis_835209_Kita-Einrichtungen_Tagespflege_2006_bis_2018.xlsx",
  paste0(tables$code, ".xlsx"))

# Collect the descriptions (rows 1 and 2 of the Excel) and the check results
row_table <- c(gemeindeschluessel = "", jahr = "", kreis = "", kreis_2020 = "")
row_desc  <- c(gemeindeschluessel = "Gemeindeschlüssel (Gebietsstand 31.12. des Jahres)",
               jahr       = "Jahr",
               kreis      = "Kreisschlüssel (Gebietsstand 31.12. des Jahres)",
               kreis_2020 = "Kreisschlüssel (Gebietsstand 31.12.2020)")
tables$status <- ""; tables$jahre <- ""; tables$n_variablen <- 0
tables$n_ueber_kreis <- 0; tables$n_ueber_kreis_vorjahr <- 0
tables$n_ueber_kreis_2020 <- 0; tables$n_ohne_wert <- 0
pruefung <- data.frame()

kreise_2006 <- unique(base$kreis[base$jahr == 2006])

for (i in seq_len(nrow(tables))) {
  file <- file.path(regio_dir, tables$datei[i])

  # Yearly files (e.g. "12711-01-03-4_2002.xlsx", "..._2003.xlsx", ...)
  yearly <- list.files(regio_dir, full.names = TRUE,
                       pattern = paste0("^", tables$code[i],
                                        "_[0-9]{4}\\.xlsx$"))

  # Missing file: add an empty flag column and go to the next table
  if (!file.exists(file) && length(yearly) == 0) {
    cat("FEHLT:", tables$code[i], "-", tables$titel[i], "\n")
    flag <- paste0(tables$prefix[i], "_FEHLT")
    base[[flag]]    <- NA
    row_table[flag] <- tables$code[i]
    row_desc[flag]  <- paste("FEHLT NOCH:", tables$titel[i])
    tables$status[i] <- "FEHLT - Datei ablegen und Skript neu laufen lassen"
    next
  }

  # Read the table
  cat("Lese:", tables$code[i], "\n")
  if (tables$code[i] == "Destatis_835209") {
    tab <- read_destatis_all(file, kreise_2006)
  } else if (file.exists(file)) {
    tab <- read_regio(file, tables$prefix[i])
  } else {
    # one file per year -> read each year (year = last
    # 4 digits of the file name) and put the years below each other
    yrs_files <- as.integer(sub(".*_([0-9]{4})\\.xlsx$", "\\1", yearly))

    # Check the year in the title of each file (cell A3,
    # e.g. "Jahr: 2005") against the year in the file name. If they differ,
    # the file was saved under a wrong name: we use the year from the title
    # and print a warning. If two files contain the same year, it is used
    # only once.
    yrs_title <- sapply(yearly, function(f) {
      a3 <- read_excel(f, range = "A3", col_names = FALSE)[[1]]
      as.integer(sub(".*([0-9]{4}).*", "\\1", a3))
    })
    wrong <- yrs_title != yrs_files
    if (any(wrong)) {
      cat("  Achtung: Dateiname und Jahr im Titel passen nicht:\n")
      cat(paste0("    ", basename(yearly[wrong]), " enthaelt Jahr ",
                 yrs_title[wrong], "\n"), sep = "")
    }
    yrs_files <- yrs_title
    dup <- duplicated(yrs_files)
    if (any(dup)) {
      cat("  Achtung: Jahr doppelt, nur einmal verwendet:",
          yrs_files[dup], "\n")
    }
    yearly    <- yearly[!dup]
    yrs_files <- yrs_files[!dup]

    parts <- lapply(seq_along(yearly), function(k)
      read_regio(yearly[k], tables$prefix[i], year = yrs_files[k]))
    # All years must have the same variables (same table layout)
    stopifnot(all(sapply(parts, function(p) identical(p$desc, parts[[1]]$desc))))
    tab <- list(data = do.call(rbind, lapply(parts, `[[`, "data")),
                desc = parts[[1]]$desc)
  }

  # Attach it to the base
  res  <- attach_table(base, tab$data)
  base <- res$base

  # Remember descriptions and results of the checks
  row_table[names(tab$desc)] <- tables$code[i]
  row_desc[names(tab$desc)]  <- tab$desc
  yrs <- range(tab$data$jahr)
  tables$status[i]             <- "eingelesen"
  tables$jahre[i]              <- paste(yrs[1], "-", yrs[2])
  # Tables from yearly files: is a year missing in between (file not
  # downloaded)? (Not checked for other tables: e.g. elections are only
  # every 4 years.)
  gap <- setdiff(max(yrs[1], 2002):min(yrs[2], 2020), tab$data$jahr)
  if (!file.exists(file) && length(gap) > 0) {
    tables$status[i] <- paste("eingelesen, es fehlt Jahr:",
                              paste(gap, collapse = ", "))
    cat("  Achtung: Jahr fehlt:", gap, "\n")
  }
  tables$n_variablen[i]        <- length(tab$desc)
  tables$n_ueber_kreis[i]      <- res$n_kreis
  tables$n_ueber_kreis_vorjahr[i] <- res$n_vorjahr
  tables$n_ueber_kreis_2020[i] <- res$n_2020
  tables$n_ohne_wert[i]        <- res$n_missing
  if (res$n_missing > 0) {
    # Count Gemeinden per Kreis and year without value
    miss <- aggregate(list(n_gemeinden = rep(1, nrow(res$missing))),
                      by = res$missing, FUN = sum)
    pruefung <- rbind(pruefung, data.frame(tabelle = tables$code[i], miss))
  }
}


# ------------------------------------------------------------------------------
# PART 6: Checks
# ------------------------------------------------------------------------------

# Check: still exactly one row per Gemeinde and year (no Gemeinde lost or
# doubled by attaching the tables)
stopifnot(nrow(base) == n_base,
          !any(duplicated(base[, c("gemeindeschluessel", "jahr")])))

# Show the results per table in the console
cat("\nResults per table:\n")
print(tables[, c("code", "jahre", "n_variablen", "n_ueber_kreis",
                 "n_ueber_kreis_vorjahr", "n_ueber_kreis_2020",
                 "n_ohne_wert")], row.names = FALSE)

# Drop the helper column, it is not part of the output
base$kreis_vorjahr <- NULL


# ------------------------------------------------------------------------------
# PART 6b: Keep only the selected variables
# ------------------------------------------------------------------------------
# The file Data/Regionaldaten/variablenliste.xlsx lists
# ALL possible variables (one row each). Variables with an "x" in column
# "behalten?" are kept, all others are dropped here. The list itself is not
# changed by this script, so all possible variables stay documented there.
# To add or remove a variable: set or delete the "x" and run the script again.
var_list <- as.data.frame(read_excel(
  file.path(data_dir, "Regionaldaten", "variablenliste.xlsx")))
mark <- var_list[[grep("behalt", names(var_list))[1]]]   # column "behalten?"
keep <- var_list$variable[tolower(trimws(mark)) %in% "x"]

# The 4 key columns are always kept
keep <- union(c("gemeindeschluessel", "jahr", "kreis", "kreis_2020"), keep)

# Check: every marked variable exists in the data (e.g. no typo, and the
# numbering of a table has not changed after a new download)
unknown <- setdiff(keep, names(base))
if (length(unknown) > 0) {
  stop("Marked in variablenliste.xlsx but not in the data: ",
       paste(unknown, collapse = ", "))
}

# Keep the marked variables (in the original order of the columns)
base <- base[, names(base) %in% keep]
cat("\nKept variables:", ncol(base) - 4, "(plus 4 key columns)\n")

# Number of kept variables per table (shown in sheet "tabellen")
tables$n_behalten <- sapply(tables$code, function(k)
  sum(row_table[names(base)] %in% k))


# ------------------------------------------------------------------------------
# PART 6c: Attach the Hebesätze (Gemeinde level)
# ------------------------------------------------------------------------------
# The Hebesätze (Grundsteuer A, Grundsteuer B,
# Gewerbesteuer) come from hebesätze.xlsx (made by 01_build_hebesaetze.R).
# Unlike all other variables they are on GEMEINDE level, so they are merged
# directly on gemeindeschluessel x jahr. They are always kept (not controlled
# by variablenliste.xlsx). Years: 2003-2020 (2000-2002 stay empty).
heb_file <- file.path(regio_dir, "hebesätze.xlsx")   # "hebesätze.xlsx"
heb <- as.data.frame(read_excel(heb_file, sheet = "daten",
  col_types = c("text", "numeric", "numeric", "numeric", "numeric")))
# New names (max. 12 characters)
names(heb) <- c("gemeindeschluessel", "jahr",
                "heb_grst_a", "heb_grst_b", "heb_gewst")
stopifnot(!any(duplicated(heb[, c("gemeindeschluessel", "jahr")])))

# Merge: for each row of the base, find the same Gemeinde and year
key_base <- paste(base$gemeindeschluessel, base$jahr)
key_heb  <- paste(heb$gemeindeschluessel, heb$jahr)
m <- match(key_base, key_heb)
base$heb_grst_a <- heb$heb_grst_a[m]
base$heb_grst_b <- heb$heb_grst_b[m]
base$heb_gewst  <- heb$heb_gewst[m]

# Rows 1 and 2 of the Excel (source and description)
row_table[c("heb_grst_a", "heb_grst_b", "heb_gewst")] <- "hebesätze.xlsx"
row_desc["heb_grst_a"] <- "Hebesatz Grundsteuer A in % (Gemeindeebene)"
row_desc["heb_grst_b"] <- "Hebesatz Grundsteuer B in % (Gemeindeebene)"
row_desc["heb_gewst"]  <- "Hebesatz Gewerbesteuer in % (Gemeindeebene)"

# Checks
# a) Gemeinden in the Hebesätze that are not in the base (e.g. different
#    reference date 30.06. vs. 31.12.): their values cannot be used
not_used <- heb[!(key_heb %in% key_base), c("gemeindeschluessel", "jahr")]
cat("\nHebesaetze: Gemeinde-Jahre ohne passende Gemeinde in der Basis:",
    nrow(not_used), "\n")
if (nrow(not_used) > 0) print(not_used, row.names = FALSE)
# b) Gemeinde-years 2003-2020 without any Hebesatz (mostly gemeindefreie
#    Gebiete, which have no taxes) -> sheet "pruefung", per Kreis and year
no_heb <- base$jahr %in% heb$jahr & is.na(base$heb_grst_a) &
  is.na(base$heb_grst_b) & is.na(base$heb_gewst)
if (any(no_heb)) {
  miss <- aggregate(list(n_gemeinden = rep(1, sum(no_heb))),
                    by = base[no_heb, c("kreis", "jahr")], FUN = sum)
  pruefung <- rbind(pruefung,
                    data.frame(tabelle = "hebesätze.xlsx", miss))
}
# c) One row for the Hebesätze in sheet "tabellen"
new_row <- tables[1, ]
new_row[] <- NA
new_row$code   <- "hebesätze.xlsx"
new_row$prefix <- "heb"
new_row$titel  <- "Hebesätze der Realsteuern (Gemeindeebene, 01_build_hebesaetze.R)"
new_row$datei  <- "hebesätze.xlsx"
new_row$status <- paste0("eingelesen (Gemeindeebene), ohne passende Gemeinde: ",
  if (nrow(not_used) > 0) paste(paste(not_used$gemeindeschluessel,
                                      not_used$jahr), collapse = ", ")
  else "keine")
new_row$jahre       <- paste(min(heb$jahr), "-", max(heb$jahr))
new_row$n_variablen <- 3
new_row$n_behalten  <- 3
new_row$n_ohne_wert <- sum(no_heb)
tables <- rbind(tables, new_row)

# Check: still one row per Gemeinde and year
stopifnot(nrow(base) == n_base)

# Order of rows 1 and 2 = order of the columns
row_table <- row_table[names(base)]
row_desc  <- row_desc[names(base)]

# Sort the check sheet
if (nrow(pruefung) > 0) {
  pruefung <- pruefung[order(pruefung$tabelle, pruefung$kreis,
                             pruefung$jahr), ]
}


# ------------------------------------------------------------------------------
# PART 7: Write the Excel file
# ------------------------------------------------------------------------------
# The sheet "daten" has ~250,000 rows x ~340 columns
# (~84 million cells). Packages like openxlsx build the whole file in memory
# and run out of memory. Therefore we write the Excel file ourselves, piece
# by piece (5,000 rows at a time), directly to disk:
#   An .xlsx file is a zip folder with a few XML text files. The data of each
#   sheet is one XML file with one <row> per row and one <c> (cell) per value.
#   We write these XML files and zip them at the end (package "zip").

# Excel column letters: 1 -> "A", 27 -> "AA", ...
col_letter <- function(i) {
  s <- ""
  while (i > 0) {
    r <- (i - 1) %% 26
    s <- paste0(LETTERS[r + 1], s)
    i <- (i - 1) %/% 26
  }
  s
}

# Text in XML must not contain &, < and >
xml_escape <- function(s) {
  s <- gsub("&", "&amp;", s, fixed = TRUE)
  s <- gsub("<", "&lt;", s, fixed = TRUE)
  gsub(">", "&gt;", s, fixed = TRUE)
}

# One cell as XML. Empty values (NA) are left out = empty cell in Excel.
# Numbers: <c r="E4"><v>123.4</v></c>, text: <c r="A4" t="inlineStr">...
make_cells <- function(v, ref) {
  out <- character(length(v))
  ok  <- !is.na(v) & v != ""
  if (is.numeric(v)) {
    out[ok] <- paste0('<c r="', ref[ok], '"><v>', sprintf("%.15g", v[ok]),
                      '</v></c>')
  } else {
    out[ok] <- paste0('<c r="', ref[ok], '" t="inlineStr"><is><t>',
                      xml_escape(as.character(v[ok])), '</t></is></c>')
  }
  out
}

# Write one sheet: optional text rows on top (head_rows), then the column
# names, then the data. freeze = TRUE freezes the first 3 rows and 4 columns.
write_sheet <- function(path, df, head_rows = list(), freeze = FALSE) {
  con <- file(path, open = "w", encoding = "UTF-8")
  on.exit(close(con))
  letters_col <- vapply(seq_along(df), col_letter, "")
  pane <- if (freeze) paste0('<sheetViews><sheetView workbookViewId="0">',
    '<pane xSplit="4" ySplit="3" topLeftCell="E4" activePane="bottomRight"',
    ' state="frozen"/></sheetView></sheetViews>') else ""
  writeLines(paste0('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>',
    '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/',
    '2006/main">', pane, '<sheetData>'), con)

  # Text rows on top + row with the column names
  top <- c(head_rows, list(names(df)))
  for (r in seq_along(top)) {
    cells <- make_cells(top[[r]], paste0(letters_col, r))
    writeLines(paste0('<row r="', r, '">', paste(cells, collapse = ""),
                      '</row>'), con)
  }

  # Data rows, 5,000 at a time
  n <- nrow(df)
  for (start in seq(1, max(n, 1), by = 5000)) {
    idx  <- start:min(n, start + 4999)
    rown <- idx + length(top)
    cells <- lapply(seq_along(df), function(j)
      make_cells(df[[j]][idx], paste0(letters_col[j], rown)))
    writeLines(paste0('<row r="', rown, '">', do.call(paste0, cells),
                      '</row>'), con)
  }
  writeLines('</sheetData></worksheet>', con)
}

# Save the same data also as R file (.rds), next to the
# Excel file. It is much smaller and faster to open in R:
#   d <- readRDS(".../regionaldaten_gemeinde_jahr.rds")
# The source table and the description of each column are stored as
# attributes: attr(d, "tabelle") and attr(d, "beschreibung").
rds_file <- sub("\\.xlsx$", ".rds", out_file)
dir.create(dirname(rds_file), showWarnings = FALSE)
rds <- base
attr(rds, "tabelle")      <- row_table
attr(rds, "beschreibung") <- row_desc
saveRDS(rds, rds_file)
cat("\nSaved:", rds_file, "\n")

# Write all parts of the .xlsx into a temporary folder
tmp <- file.path(tempdir(), "xlsx_build")
unlink(tmp, recursive = TRUE)
dir.create(file.path(tmp, "_rels"), recursive = TRUE)
dir.create(file.path(tmp, "xl", "_rels"), recursive = TRUE)
dir.create(file.path(tmp, "xl", "worksheets"))

sheets <- c("daten", "tabellen", "pruefung")
cat("\nWriting sheet 'daten' (takes a few minutes) ...\n")
write_sheet(file.path(tmp, "xl", "worksheets", "sheet1.xml"), base,
            head_rows = list(unname(row_table), unname(row_desc)),
            freeze = TRUE)
write_sheet(file.path(tmp, "xl", "worksheets", "sheet2.xml"), tables)
write_sheet(file.path(tmp, "xl", "worksheets", "sheet3.xml"), pruefung)

# The small "administrative" files every .xlsx needs
ns_rel <- "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
ns_ct  <- "application/vnd.openxmlformats-officedocument.spreadsheetml"
writeLines(paste0(
  '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>',
  '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">',
  '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>',
  '<Default Extension="xml" ContentType="application/xml"/>',
  '<Override PartName="/xl/workbook.xml" ContentType="', ns_ct, '.sheet.main+xml"/>',
  '<Override PartName="/xl/styles.xml" ContentType="', ns_ct, '.styles+xml"/>',
  paste0('<Override PartName="/xl/worksheets/sheet', 1:3,
         '.xml" ContentType="', ns_ct, '.worksheet+xml"/>', collapse = ""),
  '</Types>'), file.path(tmp, "[Content_Types].xml"))
writeLines(paste0(
  '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>',
  '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
  '<Relationship Id="rId1" Type="', ns_rel, '/officeDocument" Target="xl/workbook.xml"/>',
  '</Relationships>'), file.path(tmp, "_rels", ".rels"))
writeLines(paste0(
  '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>',
  '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"',
  ' xmlns:r="', ns_rel, '"><sheets>',
  paste0('<sheet name="', sheets, '" sheetId="', 1:3, '" r:id="rId', 1:3,
         '"/>', collapse = ""),
  '</sheets></workbook>'), file.path(tmp, "xl", "workbook.xml"))
writeLines(paste0(
  '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>',
  '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
  paste0('<Relationship Id="rId', 1:3, '" Type="', ns_rel,
         '/worksheet" Target="worksheets/sheet', 1:3, '.xml"/>', collapse = ""),
  '<Relationship Id="rId4" Type="', ns_rel, '/styles" Target="styles.xml"/>',
  '</Relationships>'), file.path(tmp, "xl", "_rels", "workbook.xml.rels"))
writeLines(paste0(
  '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>',
  '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">',
  '<fonts count="1"><font><sz val="11"/><name val="Calibri"/></font></fonts>',
  '<fills count="2"><fill><patternFill patternType="none"/></fill>',
  '<fill><patternFill patternType="gray125"/></fill></fills>',
  '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>',
  '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>',
  '<cellXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/></cellXfs>',
  '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>',
  '</styleSheet>'), file.path(tmp, "xl", "styles.xml"))

# Zip everything into the .xlsx file and delete the temporary folder
dir.create(dirname(out_file), showWarnings = FALSE)
unlink(out_file)
zip::zip(out_file, files = c("[Content_Types].xml", "_rels", "xl"),
         root = tmp)
unlink(tmp, recursive = TRUE)
cat("\nSaved:", out_file, "\n")


base_saver <- base 

base <- base_saver

## create the control variables to minimize the ones that need to be merged;
## e.g. already compute female share and only keep that, not both nominator and denominator
## also: if kreise were merged/ changed later always keep values of the 2020 area
library(data.table)
library(readxl)
library(ggplot2)
setDT(base)

# ------------------------------------------------------------------------------
# 1. Rename and build COUNT variables (still on Gemeinde x year level)
# ------------------------------------------------------------------------------
# kids below 3, 3-6, 6-10
setnames(base, "bev_01", "kids_03")
setnames(base, "bev_04", "kids_36")
setnames(base, "bev_07", "kids_610")

# all 20-40 and women 20-40 (counts, the share is built after aggregating)
base[, bev_2040  := bev_19 + bev_22 + bev_25 + bev_28]
base[, bev_w2040 := bev_21 + bev_24 + bev_27 + bev_30]

# women 60+ (potential grandmothers)
base[, bev_w65p := bev_48 + bev_51]

# women of working age 15-65 (denominator of the female employment rate):
# 15-18, 18-20, 20-25, 25-30, 30-35, 35-40, 40-45, 45-50, 50-55, 55-60, 60-65
base[, bev_w1865 :=  bev_18 + bev_21 + bev_24 + bev_27 + bev_30 +
       bev_33 + bev_36 + bev_39 + bev_42 + bev_45]

# female employees subject to social security, place of residence, all ages
setnames(base, "svb_umf_15", "svb_w")

# population, births
setnames(base, "bev_52", "pop")
setnames(base, "geb_01", "births")

# people 18-50 years old moving across municipality / county borders
base[, in_gem_1850  := wan_gem_07 + wan_gem_13 + wan_gem_19]
base[, out_gem_1850 := wan_gem_10 + wan_gem_16 + wan_gem_22]
base[, in_kr_1850   := wan_kr_07 + wan_kr_13 + wan_kr_19]
base[, out_kr_1850  := wan_kr_10 + wan_kr_16 + wan_kr_22]

# unemployed
setnames(base, "alo_01", "unemployed")

# turnout elections (in %)
setnames(base, "btw_02", "turnout")

# employees kita
setnames(base, "kita_pers_01", "empl_paed")
setnames(base, "kita_pers_08", "tagespfl")

# gewerbeanmeldungen / -abmeldungen
setnames(base, c("gew_01", "gew_02", "gew_03", "gew_04"),
         c("gew_an_01", "gew_an_02", "gew_an_03", "gew_an_04"))
setnames(base, c("gew_06", "gew_07", "gew_08", "gew_09"),
         c("gew_ab_01", "gew_ab_02", "gew_ab_03", "gew_ab_04"))

# debt municipalities (table changes in 2010)
base[, debt := schuld_a_01]
base[is.na(debt), debt := schuld_b_02]

# einnahmen, ausgaben
setnames(base, "einn_01", "einnahmen")
setnames(base, "ausg_01", "ausgaben")
setnames(base, "ausg_03", "ausg_pers")

# bip per capita
setnames(base, "bip_03", "bip_pc")

# kids in childcare, numbers
setnames(base, "dk_u3",    "no_cc_03")
setnames(base, "dk_u3_gt", "no_cc_03_gt") # ganztags, 7+ hours
setnames(base, "dk_36",    "no_cc_36")
# kids in childcare, quota (official Betreuungsquote, Destatis):
# kids in Kita + Tagespflege / children of the age group on 31.12. of the previous year
setnames(base, "dk_u3_q", "cc_rate_03")
setnames(base, "dk_36_q", "cc_rate_36")
#base[, cc_rate_03 := cc_rate_03 / 100]  # % -> share (0-1)
#base[, cc_rate_36 := cc_rate_36 / 100]

# Urban/ Rural DUmmy
kt_file <- file.path(bbsr_dir, "siedlungsstrukt-kreistypen-2018.xlsx")

# Rows 1-3 = title, labels and short names -> data start in row 4.
# Columns by position: 1 = krs18 (8-digit code), 14 = ktyp4 (Kreistyp 1-4),
# 16 = slraum (1 = staedtischer Raum, 2 = laendlicher Raum)
kt <- as.data.table(read_excel(kt_file, sheet = "Kreise", skip = 3,
                               col_names = FALSE, .name_repair = "minimal"))
kt <- kt[, .(kreis_2020 = sprintf("%05d", as.integer(kt[[1]]) %/% 1000),  # 1001000 -> "01001"
             ktyp       = as.integer(kt[[14]]),
             slraum     = as.integer(kt[[16]]))]
kt <- kt[!is.na(ktyp)]

# Urban dummy: 1 = kreisfreie Grossstadt or staedtischer Kreis, 0 = laendlicher Kreis
kt[, urban := as.integer(ktyp %in% c(1, 2))]

stopifnot(nrow(kt) == 401)   # all Kreise of 2018/2020
base <- merge(base, kt[, c("urban", "kreis_2020")], by = "kreis_2020", all.x = TRUE)
stopifnot(!anyNA(base$urban))   # every Kreis has a type

# ------------------------------------------------------------------------------
# 2. Kreis variables: aggregate to kreis_2020 x year
# ------------------------------------------------------------------------------
# Before a reform, today's kreis_2020 consists of several old Kreise (or of
# parts of them). The Kreis variables are therefore combined over the old
# Kreise, so that all Gemeinden of one kreis_2020 get the same values in a
# year. Weights: BBSR Umsteigeschluessel Kreise (population shares).
# Example 1: In 2010, Kreis A and Kreis B are fully merged -> their population is summed up
# Example 2: In 2010, Kreis A is dissolved. Some municipalities go to Kreis B, some to Kreis C.
# I take population of Kreis A before 2010 and by population share going to Kreis B or C assign
# the historical values to Kreis B and C (on top of their values).

# (a) Counts from tables on the territorial status of each year:
#     weighted SUM over the old Kreise
sum_vars <- c("flaeche_01", "kids_03", "kids_36", "kids_610", "bev_2040",
              "bev_w2040", "bev_w65p", "bev_w1865", "pop", "births",
              "in_gem_1850", "out_gem_1850", "in_kr_1850",
              "out_kr_1850", "svb_w",
              "svb_umf_03", "svb_umf_09", "svb_umf_13", "svb_umf_16",
              "svb_abs_03", "svb_abs_09", "svb_abs_15",
              "unemployed", "btw_03", "btw_04",
              "empl_paed", "tagespfl", "nl_01", "nl_16",
              "gew_an_01", "gew_an_02", "gew_an_03", "gew_an_04",
              "gew_ab_01", "gew_ab_02", "gew_ab_03", "gew_ab_04",
              "debt", "einnahmen", "ausgaben", "ausg_pers",
              "no_cc_03", "no_cc_03_gt",
              "no_cc_36")

# (b) Tables that already show ALL years on today's territorial status:
#     take the value of kreis_2020 directly (no weighting, no summing)
one_vars <- c(paste0("etw_0", 1:8), paste0("arbn_0", 1:8),
              paste0("selbst_0", 1:8), "bip_pc", "urban")

# (c) Rates: weighted MEAN over the old Kreise (summing rates makes no sense).
#     Weight = Umsteigeschluessel share x size of the relevant population
rate_vars <- c(turnout    = "pop",     # turnout weighted by population
               cc_rate_03 = "kids_03",
               cc_rate_36 = "kids_36")  # quota under 3 weighted by children under 3

# (d) Gemeinde level: stay as they are, NOT aggregated
gem_vars <- c("heb_grst_a", "heb_grst_b", "heb_gewst")


# --- Weights: share of an old Kreis (status of year t) in each kreis_2020 ---
# The BBSR file has one sheet per year pair "t-(t+1)": old Kreis (column A),
# population share (column D), new Kreis (column I). We chain these shares
# from each year up to 2020.
kreis_file <- file.path(bbsr_dir, "umsteigeschluessel-ref-kreise-1990-2024.xlsx")

read_kreis_sheet <- function(t) {
  x <- read_excel(kreis_file, sheet = paste0(t, "-", t + 1),
                  col_names = FALSE, .name_repair = "minimal")
  x <- data.table(old = suppressWarnings(as.numeric(x[[1]])),
                  s   = suppressWarnings(as.numeric(x[[4]])),
                  new = suppressWarnings(as.numeric(x[[9]])))
  x <- x[!is.na(old) & !is.na(new)]
  # 8-digit BBSR code (Kreis x 1000) -> 5-digit Kreis code
  x[, old := sprintf("%05.0f", old %/% 1000)]
  x[, new := sprintf("%05.0f", new %/% 1000)]
  # The shares of an old Kreis must add up to 1. In a few cases the BBSR
  # file does not (e.g. Cochem-Zell / Mayen-Koblenz 2014-2016), so we
  # rescale them to 1.
  x[, s := s / sum(s), by = old]
  x
}

# 2020: every Kreis belongs fully to itself
w_next  <- unique(read_kreis_sheet(2019)[, .(kreis = new, kreis_2020 = new, w = 1)])
weights <- copy(w_next)[, jahr := 2020L]
# Go back year by year: share(t -> 2020) = share(t -> t+1) x share(t+1 -> 2020)
for (t in 2019:2000) {
  w_t <- merge(read_kreis_sheet(t), w_next, by.x = "new", by.y = "kreis",
               allow.cartesian = TRUE)
  w_t <- w_t[, .(w = sum(s * w)), by = .(kreis = old, kreis_2020)]
  weights <- rbind(weights, copy(w_t)[, jahr := t])
  w_next  <- w_t
}

# Check: every Kreis-year of the base has weights
stopifnot(nrow(fsetdiff(unique(base[, .(kreis, jahr)]),
                        unique(weights[, .(kreis, jahr)]))) == 0)


# --- (a) weighted sums ---
# Long format: one row per old Kreis, year, variable and value. (In a few
# reform years the Gemeinden of one Kreis carry the values of different old
# Kreise, e.g. Mecklenburg-Vorpommern 2011; then each value is one old Kreis
# and they are added up.)
long <- melt(base[, c("kreis", "jahr", sum_vars), with = FALSE],
             id.vars = c("kreis", "jahr"), variable.factor = FALSE)
long <- unique(long)
long <- merge(long, weights, by = c("kreis", "jahr"), allow.cartesian = TRUE)
# NA stays NA (if one old Kreis is missing, the sum is missing)
agg_sum <- long[, .(value = sum(value * w)), by = .(kreis_2020, jahr, variable)]
agg_sum <- dcast(agg_sum, kreis_2020 + jahr ~ variable, value.var = "value")

# --- (b) values on 2020 status: one value per kreis_2020 and year ---
# Take the value of the Gemeinden whose Kreis IS the kreis_2020 (= value of
# this Kreis in the table). Gemeinden that changed to this Kreis later (e.g.
# 3 Gemeinden from Cochem-Zell to Rhein-Hunsrueck in 2014) still carry the
# value of their old Kreis in earlier years, so they are not used. If there
# is no such Gemeinde (Kreis did not exist yet), all Gemeinden carry the
# value of kreis_2020 anyway.
agg_one <- unique(base[, c("kreis", "kreis_2020", "jahr", one_vars), with = FALSE])
agg_one[, own := kreis == kreis_2020]
setorder(agg_one, kreis_2020, jahr, -own)
agg_one <- agg_one[, .SD[1], by = .(kreis_2020, jahr), .SDcols = one_vars]

# --- (c) rates: weighted mean of the old Kreise ---
# (If part of a Kreis has no value, the result is NA, as for the sums.
# E.g. turnout of Staedteregion Aachen 2009, founded after the election.)
agg_rate <- unique(base[, .(kreis_2020, jahr)])
for (v in names(rate_vars)) {
  size <- rate_vars[[v]]
  r <- unique(base[, c("kreis", "jahr", v, size), with = FALSE])
  setnames(r, c("kreis", "jahr", "rate", "size"))
  r <- merge(r, weights, by = c("kreis", "jahr"))
  r <- r[, .(rate = weighted.mean(rate, w * size)), by = .(kreis_2020, jahr)]
  setnames(r, "rate", v)
  agg_rate <- merge(agg_rate, r, by = c("kreis_2020", "jahr"), all.x = TRUE)
}

kreis_data <- merge(agg_sum, agg_one, by = c("kreis_2020", "jahr"))
kreis_data <- merge(kreis_data, agg_rate, by = c("kreis_2020", "jahr"))

# Shares, computed from the aggregated counts
kreis_data[, sh_fem_2040  := bev_w2040 / bev_2040]
kreis_data[, sh_fem_ptime := svb_umf_09 / (svb_umf_03 + svb_umf_09)]
kreis_data[, sh_fem_acad  := svb_abs_15 / (svb_abs_03 + svb_abs_09 + svb_abs_15)]
kreis_data[, sh_foreign   := svb_umf_16 / svb_umf_13]
kreis_data[, sh_cdu       := btw_04 / btw_03]


# ------------------------------------------------------------------------------
# 3. Attach the Kreis variables to every Gemeinde (via kreis_2020 x year)
# ------------------------------------------------------------------------------
final_data <- merge(
  base[, c("gemeindeschluessel", "jahr", "kreis", "kreis_2020", gem_vars),
       with = FALSE],
  kreis_data, by = c("kreis_2020", "jahr"), all.x = TRUE)

# East dummy: Laender 11-16 (Berlin counts as east)
#final_data[, east := as.integer(substr(kreis_2020, 1, 2) >= "11")]

# Check: still one row per Gemeinde and year
stopifnot(nrow(final_data) == nrow(base),
          !any(duplicated(final_data[, .(gemeindeschluessel, jahr)])))


# ------------------------------------------------------------------------------
# 4. Keep the final variables (in this order)
# ------------------------------------------------------------------------------
vars_to_keep <- c("gemeindeschluessel", "jahr", "kreis", "kreis_2020", "flaeche_01",
                  "kids_03", "kids_36", "kids_610", "bev_w1865", "sh_fem_2040", "bev_w65p", "bev_w2040", "pop",
                  "births", "in_gem_1850", "out_gem_1850", "in_kr_1850", 
                  "out_kr_1850", "sh_fem_ptime", "sh_fem_acad", "sh_foreign", "unemployed", "svb_w",
                  "no_cc_03", "no_cc_03_gt", "no_cc_36",
                  "cc_rate_03", "cc_rate_36", "urban",
                  "etw_01", "etw_02", "etw_03", "etw_04", "etw_05", "etw_06", "etw_07",
                  "etw_08", "arbn_01", "arbn_02", "arbn_03", "arbn_04", "arbn_05",
                  "arbn_06", "arbn_07", "arbn_08", "selbst_01", "selbst_02", "selbst_03",
                  "selbst_04", "selbst_05", "selbst_06", "selbst_07", "selbst_08",
                  "turnout", "sh_cdu", "empl_paed", "tagespfl", "nl_01", "nl_16",
                  "gew_an_01", "gew_an_02", "gew_an_03", "gew_an_04", "gew_ab_01",
                  "gew_ab_02", "gew_ab_03", "gew_ab_04", "debt", "einnahmen", "ausgaben",
                  "ausg_pers", "bip_pc", "heb_grst_a", "heb_grst_b", "heb_gewst")

final_data <- final_data[, ..vars_to_keep]
setorder(final_data, gemeindeschluessel, jahr)


## test: Kreis variables are unique per kreis_2020 and year
kreis_vars <- setdiff(vars_to_keep, c("gemeindeschluessel", "kreis", gem_vars))
tester <- unique(final_data[, ..kreis_vars])
any(duplicated(tester[, .(kreis_2020, jahr)]))    # should be FALSE

#### SAVE

# rename gemeindeschluessel and save

library(writexl)   # install.packages("writexl") if missing

out_dir <- clean_dir   # external data for the TPP pipeline ($extpfad in tpp/config.do)

setnames(final_data, "gemeindeschluessel", "ef7")


# gemeindecharakteristika w/o kreis_2020
gem_out <- final_data[, setdiff(names(final_data), "kreis_2020"), with = FALSE]

gem_out <- gem_out[jahr > 2001,]

write_xlsx(gem_out, file.path(out_dir, "gemeindecharakteristika.xlsx"))
fwrite(gem_out, file.path(out_dir, "gemeindecharakteristika.csv"))

# save kreis_2020.xlsx and kreis_2020.csv
kreis_out <- unique(final_data[, c("ef7", "jahr", "kreis", "kreis_2020")])

kreis_out <- kreis_out[jahr > 2001,]

write_xlsx(kreis_out, file.path(out_dir, "kreis_2020.xlsx"))
fwrite(kreis_out, file.path(out_dir, "kreis_2020.csv"))



