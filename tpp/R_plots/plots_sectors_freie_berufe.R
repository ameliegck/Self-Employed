############################################################################
# plots_sectors_freie_berufe.R
#
# Horizontal bar plots of the liberal professions (Freie Berufe), ranked:
#   (1) by share of tax cases (Steuerfaelle) working in the profession
#         sectors_by_share_top<N>.pdf
#   (2) by income from liberal professional activity per tax case
#       (highest to lowest)
#         sectors_by_income_top<N>.pdf
# The top N professions are shown (N set below); all others are pooled into
# one bar "Other", which is always shown at the bottom.
#
# In the income plot, "Other" is the average income of
# the professions below the top N only (without the table's "Sonstige"), so
# it is always lower than the last ranked profession.
#
# Data: typed in below, no input file needed. Source:
#   Destatis, Lohn- und Einkommensteuerstatistik 2022, "Steuerfälle mit
#   überwiegenden Einkünften aus freiberuflicher Tätigkeit in ausgewählten
#   Freien Berufen" (as of 10 June 2026).
#   Tax cases whose income from liberal professional activity exceeds their
#   income from agriculture/forestry, trade/business and employment.
#
# File encoding: UTF-8 (German umlauts in the data block)
# Packages: ggplot2 (loaded and installed if needed via pacman)
############################################################################

# Load packages via pacman (installs it if missing)
if (!require("pacman")) install.packages("pacman")
pacman::p_load(ggplot2)      # all plots

# --------------------------------------------------------------------------
# Settings
# --------------------------------------------------------------------------
# Number of professions shown individually; all others are pooled into "Other"
n_top <- 15

# Label of the pooled bar
label_other <- "Other"

# Bar colours: one for the professions, a lighter one for "Other"
col_bars  <- "#2166AC"   # blue
col_other <- "grey70"

# Axis labels
x_label_share  <- "Share of all individuals in liberal professions"
x_label_income <- "Income from liberal professional activity per individual (EUR)"

# --------------------------------------------------------------------------
# Paths
# --------------------------------------------------------------------------
source("config.R")   # sets results_dir and plots_dir (copy config_template.R to config.R)
outputpfad <- file.path(plots_dir, "plots_sectors")
dir.create(outputpfad, showWarnings = FALSE, recursive = TRUE)

# ==========================================================================
# Data
# ==========================================================================
# One row per profession:
#   german   = name in the Destatis table (do not change, for reference only)
#   english  = label used in the plots  <-- CHANGE THE ENGLISH LABELS HERE
#   cases    = number of tax cases (Steuerfaelle)
#   income   = income from liberal professional activity, total (1,000 EUR)
# Income per tax case is computed below as income * 1000 / cases.
# The row "Sonstige" (Other) is never ranked. It is part of "Other" in the
# share plot, but not in the income plot (see top_and_other below).
d <- read.table(header = TRUE, sep = ";", quote = "", strip.white = TRUE, text = "
german                                                                                              ; english                                                  ; cases  ; income
Rechtsanwaltskanzleien, Notariate (einschl. Patentanwaltskanzleien)                                 ; Lawyers and notaries                                     ; 64665  ; 8189821
Freiberufliche Tätigkeit im Bereich sonstiger Rechtsberatung                                       ; Other legal advice                                       ; 6987   ; 701730
Wirtschafts- und vereidigte Buchprüferinnen und -prüfer                                            ; Auditors                                                 ; 1523   ; 245957
Steuerberaterinnen und -berater und Steuerbevollmächtigte                                          ; Tax advisors                                             ; 34774  ; 4744655
Sonstige Wirtschaftsberatung (ohne Vermögensberatung und -verwaltung)                              ; Other business consulting                                ; 45899  ; 3530975
Tätigkeiten im Bereich Datenverarbeitung zusammen                                                  ; IT and data processing                                   ; 30077  ; 2313444
Forschungs- und Entwicklungstätigkeit                                                              ; Research and development                                 ; 6644   ; 404212
Werbung                                                                                             ; Marketing                                              ; 1639   ; 72430
Lehrtätigkeit                                                                                      ; Teaching                                                 ; 149945 ; 4145708
Ärztinnen und Ärzte (ohne Zahnärztinnen und -ärzte)                                             ; Physicians                                               ; 115353 ; 21815967
Zahnärztinnen und -ärzte                                                                          ; Dentists                                                 ; 42594  ; 8511356
Tierärztinnen und -ärzte                                                                          ; Veterinarians                                            ; 9191   ; 918166
Sonstiges Veterinärwesen                                                                           ; Other veterinary services                                ; 1806   ; 62395
Sonstige Heilberufe                                                                                 ; Other health professions                                 ; 181996 ; 11337173
Soziale Dienste (mit Tagesbetreuung von Kindern)                                                    ; Social services (incl. child daycare)                   ; 39625  ; 1338884
Architektur, Innenarchitektur, Vermessungs- und Bauingenieurbüros (ohne Film- und Bühnenarchitektur); Architecture and civil engineering           ; 79884  ; 6607153
Ingenieurbüros für technische Fachplanung und Ingenieurdesign                                     ; Engineering and technical planning                ; 18305  ; 1439869
Technische, physikalische und chemische Untersuchung                                                ; Technical, physical, and chemical testing                            ; 422    ; 44832
Künstlerische Berufe                                                                               ; Artists                                                  ; 128493 ; 3745539
Freiberufliche Tätigkeit im Bereich Journalismus                                                   ; Journalism                                               ; 30840  ; 922489
Fotografie                                                                                          ; Photography                                              ; 13449  ; 356462
Übersetzen und Dolmetschen                                                                         ; Translation and interpreting                             ; 23195  ; 573753
Textil-, Schmuck- und Möbeldesign                                                                  ; Textile, jewellery and furniture design                  ; 33053  ; 961462
Freiberuflich tätige Sachverständige                                                              ; Expert assessors                                         ; 44363  ; 2310759
Lotsinnen und Lotsen                                                                                ; Air traffic controllers                                           ; 933    ; 148250
Sonstige                                                                                            ; Other                                                    ; 86250  ; 4966020
")
# Totals of the Destatis table, used as a check below
# (Freie Berufe insgesamt: 1,191,905 tax cases, 90,409,463 thousand EUR)
total_cases  <- 1191905
total_income <- 90409463

# Check: the professions add up to the totals of the table
# (income may differ by a few thousand EUR because Destatis rounds each row)
stopifnot(sum(d$cases) == total_cases, abs(sum(d$income) - total_income) < 10)

# Share of tax cases and income per tax case (EUR)
d$share      <- d$cases / total_cases
d$per_case   <- d$income * 1000 / d$cases

# ==========================================================================
# Helpers
# ==========================================================================
# Common look of all plots (same as in the other plot scripts), but with
# vertical grid lines, because the bars are horizontal
my_theme <-  theme_bw(base_size = 14) +
  theme(panel.grid.minor   = element_blank(),
        panel.grid.major.y = element_blank(),
        panel.border       = element_blank(),
        axis.line          = element_line(colour = "black"),
        plot.title         = element_text(hjust = 0.5),
        legend.position    = "none")

# Thousands separator for EUR values
eur <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)

# --------------------------------------------------------------------------
# Keep the top n_top professions by the variable "rank_by" and pool the
# rest into one row "Other".
#   with_sonstige = TRUE : the table's own "Sonstige" row is added to "Other"
#                          (used for the shares, so that all shares add up to 100%)
#   with_sonstige = FALSE: "Other" only contains the professions below the top
#                          n_top (used for income: "Sonstige" is an unknown mix
#                          with a high average and would push "Other" above the
#                          last ranked profession)
# For "Other": share = summed share, income per case = summed income / summed
# cases, i.e. the average income of a person in the pooled professions.
# --------------------------------------------------------------------------
top_and_other <- function(d, rank_by, with_sonstige) {
  ranked <- d[d$german != "Sonstige", ]                 # "Sonstige" is never ranked
  ranked <- ranked[order(-ranked[[rank_by]]), ]          # highest first
  top    <- head(ranked, n_top)
  rest   <- ranked[!(ranked$german %in% top$german), ]   # professions below the top n_top
  if (with_sonstige) {
    rest <- rbind(rest, d[d$german == "Sonstige", ])     # add the table's "Sonstige"
  }

  other <- data.frame(german = "(pooled)", english = label_other,
                      cases = sum(rest$cases), income = sum(rest$income))
  other$share    <- other$cases / total_cases
  other$per_case <- other$income * 1000 / other$cases

  out <- rbind(top, other)
  out$is_other <- out$english == label_other
  # Order of the bars from top to bottom: ranking, "Other" last.
  # ggplot draws the first factor level at the bottom, so the order is reversed.
  out$english <- factor(out$english, levels = rev(out$english))
  out
}

# --------------------------------------------------------------------------
# Draw a horizontal bar plot of variable "value" with a value label at the end
# of each bar
# --------------------------------------------------------------------------
plot_ranking <- function(d, value, x_label, value_label, axis_labels) {
  ggplot(d, aes(x = .data[[value]], y = english, fill = is_other)) +
    geom_col(width = 0.7) +
    geom_text(aes(label = value_label), hjust = -0.15, size = 2.8) +   # value right of the bar
    scale_fill_manual(values = c("FALSE" = col_bars, "TRUE" = col_other)) +
    scale_x_continuous(labels = axis_labels,
                       expand = expansion(mult = c(0, 0.15))) +       # room for the value labels
    labs(x = x_label, y = NULL) +
    my_theme
}

# Height of the PDF grows with the number of bars
plot_height <- 1 + 0.3 * (n_top + 1)

# ==========================================================================
# (1) Ranking by share of tax cases
# ==========================================================================
d1 <- top_and_other(d, "share", with_sonstige = TRUE)
p  <- plot_ranking(d1, "share", x_label_share,
                   value_label = sprintf("%.1f%%", 100 * d1$share),
                   axis_labels = function(x) paste0(100 * x, "%"))
p
ggsave(file.path(outputpfad, paste0("sectors_by_share_top", n_top, ".pdf")),
       p, width = 8.5, height = plot_height)

# ==========================================================================
# (2) Ranking by income per tax case (highest to lowest)
# ==========================================================================
d2 <- top_and_other(d, "per_case", with_sonstige = FALSE)
p  <- plot_ranking(d2, "per_case", x_label_income,
                   value_label = eur(round(d2$per_case)),
                   axis_labels = eur)
p
ggsave(file.path(outputpfad, paste0("sectors_by_income_top", n_top, ".pdf")),
       p, width = 8.5, height = plot_height)

# ##########################################################################
# ##########################################################################
# (3) Self-employed by economic sector, split into solo self-employed and
#     self-employed with employees (Mikrozensus 2018)
#         sectors_mz_selfemployed_top<N>.pdf
#
# Uses my_theme, eur and col_bars / col_other from above, with its own
# settings, data and helper.
#
# Source: Destatis, Mikrozensus 2018, "Selbstständige nach
#   Wirtschaftsabschnitten/-abteilungen" (Klassifikation der Wirtschaftszweige,
#   WZ 2008), press release 20/03 (PD20_N013_132).
#   https://www.destatis.de/DE/Presse/Pressemitteilungen/2020/03/PD20_N013_132.html
# All numbers in 1,000 persons.
# ##########################################################################
# ##########################################################################

# --------------------------------------------------------------------------
# Settings for (3)
# --------------------------------------------------------------------------
# Number of sectors shown individually; all others are pooled into "Other"
n_top_mz <- 15

# Colours of the two parts of each bar (same blue as above, plus a lighter
# version of it, made as the "lighter" shade in the fertility plots).
# "Other" is drawn in two greys.
col_solo       <- col_bars                                        # solo self-employed
col_employees  <- colorRampPalette(c(col_bars, "white"))(10)[4]   # with employees
col_other_solo <- col_other                                       # "Other", solo
col_other_empl <- "grey85"                                        # "Other", with employees

# Legend labels and axis label
label_solo      <- "Solo self-employed"
label_employees <- "With employees"
x_label_mz      <- "Self-employed (in 1,000 persons)"

# --------------------------------------------------------------------------
# Data (3)
# --------------------------------------------------------------------------
# One row per WZ 2008 section (letter = NACE Rev. 2 section):
#   german   = name in the Destatis table (do not change, for reference only)
#   english  = label used in the plot  <-- CHANGE THE ENGLISH LABELS HERE
#              (default: official English NACE Rev. 2 name, partly shortened)
#   total    = self-employed in total (1,000)
#   solo     = self-employed without employees (1,000)
#   empl     = self-employed with employees (1,000)
# "/" in the Destatis table (no value, number too uncertain) is entered as NA;
# "-" (nothing) as 0. Note: solo + empl can differ from total by 1 (rounding).
# The ";" in some German names is written as "," because ";" separates the columns.
mz <- read.table(header = TRUE, sep = ";", quote = "", strip.white = TRUE, text = "
german                                                                                     ; english                                              ; total ; solo ; empl
Erbringung von freiberuflichen, wissenschaftlichen und technischen Dienstleistungen        ; Liberal professional, scientific and technical services    ; 586   ; 363  ; 222
Handel, Instandhaltung und Reparatur von Kraftfahrzeugen                                   ; Wholesale and retail trade, repair of motor vehicles ; 501   ; 220  ; 281
Baugewerbe                                                                                 ; Construction                                         ; 467   ; 220  ; 248
Gesundheits- und Sozialwesen                                                               ; Human health and social work                         ; 436   ; 212  ; 224
Verarbeitendes Gewerbe                                                                     ; Manufacturing                                        ; 287   ; 120  ; 167
Erbringung von sonstigen Dienstleistungen                                                  ; Other service activities                             ; 247   ; 166  ; 81
Erbringung von sonstigen wirtschaftlichen Dienstleistungen                                 ; Administrative and support services                  ; 239   ; 135  ; 104
Gastgewerbe                                                                                ; Accommodation and food services                      ; 197   ; 50   ; 147
Erziehung und Unterricht                                                                   ; Education                                            ; 194   ; 168  ; 25
Land- und Forstwirtschaft, Fischerei                                                       ; Agriculture, forestry and fishing                    ; 189   ; 111  ; 77
Information und Kommunikation                                                              ; Information and communication                        ; 183   ; 138  ; 46
Kunst, Unterhaltung und Erholung                                                           ; Arts, entertainment and recreation                   ; 171   ; 149  ; 22
Erbringung von Finanz- und Versicherungsleistungen                                         ; Financial and insurance activities                   ; 130   ; 80   ; 50
Verkehr und Lagerei                                                                        ; Transportation and storage                           ; 98    ; 41   ; 58
Grundstücks- und Wohnungswesen                                                             ; Real estate activities                               ; 50    ; 31   ; 19
Private Haushalte mit Hauspersonal, Herstellung von Waren und Dienstleistungen durch private Haushalte ; Activities of households as employers   ; 17    ; 16   ; NA
Wasserversorgung, Abwasser- und Abfallentsorgung, Beseitigung von Umweltverschmutzungen    ; Water supply, sewerage and waste management          ; 9     ; NA   ; 6
Energieversorgung                                                                          ; Electricity, gas and steam supply                    ; 6     ; NA   ; NA
Bergbau und Gewinnung von Steinen und Erden                                                ; Mining and quarrying                                 ; NA    ; NA   ; NA
Öffentliche Verwaltung, Verteidigung, Sozialversicherung                                   ; Public administration and defence                    ; NA    ; NA   ; 0
")
# Total of the Destatis table (all sections), used as a check below
total_mz <- 4009

# Check: the sections add up to the total (up to rounding of each row)
stopifnot(abs(sum(mz$total, na.rm = TRUE) - total_mz) <= 10)

# --------------------------------------------------------------------------
# Helper (3): keep the top n_top_mz sectors by total and pool the rest into
# "Other". For "Other", the total is the sum of all known totals; the solo
# part is the sum of all known solo numbers, and "with employees" is the
# rest (total - solo), so that missing values ("/") do not get lost.
# --------------------------------------------------------------------------
top_and_other_mz <- function(mz) {
  ranked <- mz[!is.na(mz$total), ]
  ranked <- ranked[order(-ranked$total), ]                # largest first
  top    <- head(ranked, n_top_mz)
  rest   <- mz[!(mz$german %in% top$german), ]

  other_total <- sum(rest$total, na.rm = TRUE)
  other_solo  <- sum(rest$solo,  na.rm = TRUE)
  other <- data.frame(german = "(pooled)", english = label_other,
                      total = other_total, solo = other_solo,
                      empl = other_total - other_solo)

  out <- rbind(top, other)
  out$is_other <- out$english == label_other
  # Bars from top to bottom: ranking, "Other" last (first level = bottom)
  out$english <- factor(out$english, levels = rev(out$english))
  out
}

# ==========================================================================
# (3) Plot: stacked horizontal bars, solo (left) + with employees (right)
# ==========================================================================
d3 <- top_and_other_mz(mz)

# Long format: one row per sector and part of the bar
d3L <- rbind(data.frame(english = d3$english, is_other = d3$is_other,
                        part = "solo", value = d3$solo),
             data.frame(english = d3$english, is_other = d3$is_other,
                        part = "empl", value = d3$empl))
# Colour group: part of the bar, and grey for "Other"
d3L$fill <- paste0(d3L$part, ifelse(d3L$is_other, "_other", ""))
# Order of the parts in each bar: solo first (left), then with employees
d3L$fill <- factor(d3L$fill, levels = c("empl_other", "empl", "solo_other", "solo"))

p <- ggplot(d3L, aes(x = value, y = english, fill = fill)) +
  geom_col(width = 0.7) +
  # Total at the end of each bar
  geom_text(data = d3, aes(x = total, y = english, label = eur(total)),
            inherit.aes = FALSE, hjust = -0.15, size = 2.8) +
  scale_fill_manual(values = c("solo"       = col_solo,
                               "empl"       = col_employees,
                               "solo_other" = col_other_solo,
                               "empl_other" = col_other_empl),
                    breaks = c("solo", "empl"),             # legend: only the two blue parts
                    labels = c(label_solo, label_employees)) +
  scale_x_continuous(labels = eur,
                     expand = expansion(mult = c(0, 0.15))) +   # room for the totals
  labs(x = x_label_mz, y = NULL, fill = NULL) +
  my_theme +
  theme(legend.position = "bottom")                          # my_theme has no legend
p
ggsave(file.path(outputpfad, paste0("sectors_mz_selfemployed_top", n_top_mz, ".pdf")),
       p, width = 8.5, height = 1.5 + 0.3 * (n_top_mz + 1))
