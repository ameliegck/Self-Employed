# ==============================================================================
# Project:      Child Penalties
# File:         01_build_hebesaetze.R
# Created:      29 Oct 2026
# Last updated: 29 Oct 2026
# Author:       Amelie Grosenick
# ------------------------------------------------------------------------------
# Purpose:
#   Combine the yearly files "Hebesätze der Realsteuern" (all Gemeinden in
#   Germany, joint publication of the Statistische Ämter des Bundes und der
#   Länder) into ONE table:
#     gemeindeschluessel | jahr | grundsteuer_a | grundsteuer_b | gewerbesteuer
#
# Output: <data_dir>/Regionaldaten/Regionalstatistik/hebesätze.xlsx (read by 02_build_regional_data.R)
#   Sheet "daten":   one row per Gemeinde and year (2003-2020)
#   Sheet "quellen": source of each year and notes
#
# Source (Statistische Bibliothek, series "Hebesätze der Realsteuern"):
#   https://www.statistischebibliothek.de/mir/receive/NWSerie_mods_00000585
#   The yearly files were downloaded and saved with uniform names in
#   Data/Regionaldaten/Regionalstatistik/hebesaetze_rohdaten/:
#     2003.xls, 2004.xls  = file "HEBESATZ_5.XLS" (one sheet, all Gemeinden)
#     2005.xls - 2018.xls, 2019.xlsx, 2020.xlsx = one sheet per Land
#
# 2002 is missing: the 2002 edition was only published on CD-ROM, and the
# Fachserie 14 Reihe 10.1 (Realsteuervergleich 2002) only has totals by Land
# and size class, no single Gemeinden.
#
# How the files look:
#   - 2005-2020: sheets "Land 01 Schleswig-Holstein" ... "Land 16 Thüringen".
#     Other sheets ("Land 12", "Anhang Land 14", ...) list Gemeinden that were
#     dissolved in a reform, with their old rates. We do NOT use them: the
#     main sheet already contains the new Gemeinde.
#   - Columns: Jahr | Land | 12-digit Regionalschlüssel | AGS | Gemeinde |
#     Einwohner | Grundsteuer A | Grundsteuer B | Gewerbesteuer
#     (column names and order change a bit between years, so the columns
#     are found by header text or by content)
#   - In many years the AGS column is cut (e.g. 2005: "1000" for Flensburg),
#     therefore the 8-digit Gemeindeschlüssel is built from the 12-digit
#     Regionalschlüssel: first 5 digits (Land, RB, Kreis) + last 3 digits
#     (Gemeinde). 2003 has no Regionalschlüssel, there the AGS is complete.
#   - "x" = no single rate (different rates in parts of a Gemeinde after a
#     reform), "." / "-" = not available -> all empty
#
# Packages: readxl (read Excel), openxlsx (write Excel)
# ==============================================================================

library(readxl)
library(openxlsx)

# Folders: set in config.R
source("config.R")   # sets data_dir, clean_dir, fig_dir (copy config_template.R to config.R)

raw_dir  <- file.path(data_dir, "Regionaldaten", "Regionalstatistik",
                      "hebesaetze_rohdaten")
out_file <- file.path(data_dir, "Regionaldaten", "Regionalstatistik",
                      "hebesätze.xlsx")


# ------------------------------------------------------------------------------
# Function: read one sheet and keep the five columns
# ------------------------------------------------------------------------------
read_sheet <- function(file, sheet, year) {
  # Read everything as text (keeps leading zeros and symbols like "x")
  x <- as.data.frame(read_excel(file, sheet = sheet, col_names = FALSE,
                                col_types = "text", .name_repair = "minimal"))

  # Find the columns by their header text (position differs between years)
  head <- apply(x[1:6, ], 2, function(v) paste(v[!is.na(v)], collapse = " "))
  # Some sheets split words over two lines ("Grund-\nsteuer A"): join them
  head <- gsub("-\\s*\n\\s*", "", head)
  col_a   <- which(grepl("Grundsteuer A", head))[1]
  col_b   <- which(grepl("Grundsteuer B", head))[1]
  col_g   <- which(grepl("Gewerbesteuer", head))[1]

  # Data rows: first column is the year
  x <- x[trimws(x[[1]]) %in% as.character(year), ]

  # Key columns are found by their content, because their names change
  # between years ("Reg_12", "GV-ISys", "AGS", ...):
  #   12-digit Regionalschlüssel = column where the values have 12 digits
  #   8-digit AGS                = column where the values have 8 digits
  share_digits <- function(n) sapply(1:5, function(j)
    mean(grepl(paste0("^[0-9]{", n, "}$"), gsub("\\s", "", x[[j]]))))
  col_rs  <- which(share_digits(12) > 0.9)[1]
  col_ags <- which(share_digits(8) > 0.9)[1]

  # Gemeindeschlüssel: from the 12-digit Regionalschlüssel if available
  if (!is.na(col_rs)) {
    rs  <- gsub("[^0-9]", "", x[[col_rs]])
    ags <- paste0(substr(rs, 1, 5), substr(rs, 10, 12))
  } else if (!is.na(col_ags)) {
    ags <- gsub("[^0-9]", "", x[[col_ags]])
  } else {
    stop("No key column found in ", sheet, " ", year)
  }

  # Rates as numbers ("x", ".", "-" become NA = empty)
  to_num <- function(v) suppressWarnings(as.numeric(trimws(v)))
  data.frame(gemeindeschluessel = ags,
             jahr          = year,
             grundsteuer_a = to_num(x[[col_a]]),
             grundsteuer_b = to_num(x[[col_b]]),
             gewerbesteuer = to_num(x[[col_g]]),
             stringsAsFactors = FALSE)
}


# ------------------------------------------------------------------------------
# Read all years
# ------------------------------------------------------------------------------
all_years <- list()
for (year in 2003:2020) {
  file <- list.files(raw_dir, pattern = paste0("^", year, "\\.xls"),
                     full.names = TRUE)
  if (year <= 2004) {
    # 2003/2004: one sheet with all Gemeinden
    sheets <- excel_sheets(file)[1]
  } else {
    # 2005-2020: main sheets "Land 01 <name>" ... "Land 16 <name>"
    sheets <- grep("^Land [0-9]{2} \\S", excel_sheets(file), value = TRUE)
    if (length(sheets) != 16) stop("Year ", year, ": not 16 Land sheets")
  }
  all_years[[as.character(year)]] <-
    do.call(rbind, lapply(sheets, function(s) read_sheet(file, s, year)))
  cat(year, ":", nrow(all_years[[as.character(year)]]), "Gemeinden\n")
}
heb <- do.call(rbind, all_years)
rownames(heb) <- NULL

# A few Gemeinden appear twice in one year. Keep the first row (= main row
# of the Gemeinde):
#   - 2005: Kreis Demmin (13062...) is listed twice with identical values
#   - 2014: Bad Kreuznach (07133006) has a second row for the newly merged
#     Stadtteil Bad Münster am Stein-Ebernburg with its old rates
dup <- duplicated(heb[, c("gemeindeschluessel", "jahr")])
cat("Dropped duplicate rows:", sum(dup), "\n")
heb <- heb[!dup, ]


# ------------------------------------------------------------------------------
# Checks
# ------------------------------------------------------------------------------
# 1. Every Gemeindeschlüssel has 8 digits
stopifnot(all(grepl("^[0-9]{8}$", heb$gemeindeschluessel)))
# 2. Every Gemeinde appears only once per year
stopifnot(!any(duplicated(heb[, c("gemeindeschluessel", "jahr")])))
# 3. Rates are in a plausible range (Hebesätze in %). Extreme values exist
#    in the source and are kept as published, e.g. Grundsteuer A of 1900 %
#    in some Gemeinden of Kreis Calw, or 0 % in some small Gemeinden.
rates <- unlist(heb[, c("grundsteuer_a", "grundsteuer_b", "gewerbesteuer")])
stopifnot(all(rates[!is.na(rates)] >= 0 & rates[!is.na(rates)] <= 2500))

# Overview: Gemeinden and empty cells per year
overview <- aggregate(
  cbind(n_gemeinden = 1,
        leer_grundsteuer_a = is.na(grundsteuer_a),
        leer_grundsteuer_b = is.na(grundsteuer_b),
        leer_gewerbesteuer = is.na(gewerbesteuer)) ~ jahr,
  data = heb, FUN = sum)
print(overview, row.names = FALSE)


# ------------------------------------------------------------------------------
# Export
# ------------------------------------------------------------------------------
heb <- heb[order(heb$gemeindeschluessel, heb$jahr), ]

quellen <- data.frame(
  jahr  = c(2002, 2003:2020),
  quelle = c("fehlt - nur als CD-ROM veröffentlicht",
             rep("Hebesätze der Realsteuern (Statistische Ämter des Bundes und der Länder), Statistische Bibliothek NWSerie_mods_00000585", 18)),
  datei = c("", "hebesaetze_rohdaten/2003.xls (HEBESATZ_5.XLS)",
            "hebesaetze_rohdaten/2004.xls (HEBESATZ_5.XLS)",
            paste0("hebesaetze_rohdaten/", 2005:2020,
                   ifelse(2005:2020 >= 2019, ".xlsx", ".xls")))
)
quellen <- merge(quellen, overview, all.x = TRUE)
hinweis <- c(
  "Hebesätze in Prozent, Stand jeweils im Berichtsjahr.",
  "Leere Zellen: 'x' (in Gemeindeteilen gelten nach einer Gebietsreform unterschiedliche Hebesätze) oder keine Angabe.",
  "Gemeindeschlüssel = Gebietsstand der jeweiligen Ausgabe; 8-stellig aus dem 12-stelligen Regionalschlüssel gebildet.",
  "Ergänzungsblätter für aufgelöste Gemeinden ('Land 12', 'Anhang Land 14' usw.) wurden nicht übernommen.",
  "Doppelte Einträge: 2005 Kreis Demmin doppelt (identisch), 2014 Bad Kreuznach mit Extrazeile für den Stadtteil Bad Münster am Stein-Ebernburg - jeweils die erste Zeile (Hauptzeile) behalten.")

wb <- createWorkbook()
addWorksheet(wb, "daten")
writeData(wb, "daten", heb)
freezePane(wb, "daten", firstRow = TRUE)
addWorksheet(wb, "quellen")
writeData(wb, "quellen", quellen)
writeData(wb, "quellen", data.frame(hinweis = hinweis),
          startRow = nrow(quellen) + 3)
saveWorkbook(wb, out_file, overwrite = TRUE)
cat("\nSaved:", out_file, "\n")
