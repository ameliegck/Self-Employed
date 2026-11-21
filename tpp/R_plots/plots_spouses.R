############################################################################
# plots_spouses.R
#
# Child penalty plots of married couples by employment type of both spouses
# (results of 05_spouses.do, sample DSampleAll, total income).
# Same look as plots_gaps_penalties.R:
#   - female orange #E6750A, male blue #2166AC, solid lines, filled points
#   - 95% CI as ribbon (30% transparent)
#   - same theme (my_theme), legend at the bottom (Female first)
#   - box with short-run (+1 to +3) and long-run (+1 to +10) averages
#
# Four plots, one per couple type (employment type in the pre-birth year).
# Each plot shows the wife's and the husband's child penalty:
#
#   Plot                        Wife (Finc) from          Husband (Minc) from
#   (1) both SE                 SEman_SEwomen             SEwoman_SEmen
#   (2) wife SE, husband empl.  EMPLman_SEwomen           SEwoman_EMPLmen
#   (3) wife empl., husband SE  SEman_EMPLwomen           EMPLwoman_SEmen
#   (4) both employed           EMPLman_EMPLwomen         EMPLwoman_EMPLmen
#
# Wife and husband come from two separate regressions (05_spouses.do,
# sections 2 and 3), whose samples are defined slightly differently:
#   - wife regressions:    "EMPLman"   = husband NOT self-employed
#                          (DPreEntrInc_M == 0, may include no income)
#   - husband regressions: "EMPLwoman" = wife NOT self-employed
#                          (DPreEntrInc == 0, may include no income)
#   - "EMPLmen" / "EMPLwomen" in the second part of the name = main income wage
# So in plots (2)-(4) the two lines are based on almost, but not exactly,
# the same couples.
#
# Packages: readxl, ggplot2 (loaded and installed if needed via pacman)
############################################################################

# Load packages via pacman (installs them if missing)
if (!require("pacman")) install.packages("pacman")
pacman::p_load(readxl,       # read the Excel results
               ggplot2)      # all plots

# --------------------------------------------------------------------------
# Settings: plots, labels, colours, switches
# --------------------------------------------------------------------------
# The four plots: file name of the PDF, Excel file for the wife, Excel file
# for the husband, title (only shown if show_title = TRUE)
plots <- list(
  list(name  = "wSE_hSE",     file_f = "SEman_SEwomen_DSampleAll.xlsx",
       file_m = "SEwoman_SEmen_DSampleAll.xlsx",
       title = "Wife self-employed, husband self-employed"),
  list(name  = "wSE_hEMPL",   file_f = "EMPLman_SEwomen_DSampleAll.xlsx",
       file_m = "SEwoman_EMPLmen_DSampleAll.xlsx",
       title = "Wife self-employed, husband employed"),
  list(name  = "wEMPL_hSE",   file_f = "SEman_EMPLwomen_DSampleAll.xlsx",
       file_m = "EMPLwoman_SEmen_DSampleAll.xlsx",
       title = "Wife employed, husband self-employed"),
  list(name  = "wEMPL_hEMPL", file_f = "EMPLman_EMPLwomen_DSampleAll.xlsx",
       file_m = "EMPLwoman_EMPLmen_DSampleAll.xlsx",
       title = "Wife employed, husband employed")
)

# Income type: total income (sheets "Finc" and "Minc")
income <- "inc"

# Labels of the lines in the legend. Change the text on the right side only.
labels <- c("F" = "Female",
            "M" = "Male")

# Axis labels
x_label <- "Event time around birth"
y_label <- "Earnings relative to t = \u22121"

# Colours and line types (same as in the child penalty plots)
colours   <- c("F" = "#E6750A",    # female orange
               "M" = "#2166AC")    # male blue
linetypes <- c("F" = "solid",
               "M" = "solid")

# Show the title above each plot? (FALSE = no title, as in the other plots;
# the couple type is then only in the file name)
show_title <- FALSE

# Show the box with the short-run (+1 to +3) and long-run (+1 to +10)
# averages in the upper right corner of each plot? TRUE = yes, FALSE = no
show_averages <- TRUE

# Range of the y axis and distance between the y axis labels / grid lines.
# The same range is used in all four plots, so they can be compared.
# The wives' penalties go down to about -0.8; the husbands in SE-SE couples
# go up to about +1.26 at event +10 (their CI up to about +2.2 is cut off).
y_min  <- -1
y_max  <-  1.4
y_step <-  0.2

# Event window
xmin <- -4
xmax <- 10

# --------------------------------------------------------------------------
# Paths
# --------------------------------------------------------------------------
# Folder with the Excel results
source("config.R")   # sets results_dir and plots_dir (copy config_template.R to config.R)
ergebnisspfad <- results_dir[1]   # folder with the released Excel results of 05_spouses.do
# Folder where the PDFs are saved (created if it does not exist)
outputpfad    <- file.path(plots_dir, "plots_gaps")
dir.create(outputpfad, showWarnings = FALSE, recursive = TRUE)

# ==========================================================================
# Helpers
# ==========================================================================
# --------------------------------------------------------------------------
# Read one sheet and add the group code ("F" or "M").
# Returns NULL (with a message) if the file or the sheet does not exist.
# --------------------------------------------------------------------------
read_gap <- function(file, sheet, group) {
  path <- file.path(ergebnisspfad, file)
  if (!file.exists(path)) {
    message("File not found: ", file)
    return(NULL)
  }
  if (!(sheet %in% excel_sheets(path))) {
    message("Sheet ", sheet, " not found in ", file)
    return(NULL)
  }
  d <- read_excel(path, sheet = sheet)
  d <- d[, c("event_time", "gap", "gap_lb", "gap_ub")] # keep what we plot
  d$event <- d$event_time - 10                         # convert back to birth = 0
  d$group <- group
  d
}

# --------------------------------------------------------------------------
# Text with the short-run and long-run averages, one line per group
#   short run = mean of gap over event +1 to +3
#   long run  = mean of gap over event +1 to +10
# Uses the full data (before the event window is cut).
# --------------------------------------------------------------------------
avg_text <- function(d, groups) {
  lines <- c()
  for (g in groups) {
    if (!(g %in% d$group)) next
    sr <- mean(d$gap[d$group == g & d$event >= 1 & d$event <= 3])
    lr <- mean(d$gap[d$group == g & d$event >= 1 & d$event <= 10])
    # Show as percent with one decimal, e.g. -0.233 -> "-23.3%"
    lines <- c(lines, sprintf("%s: short run (+1 to +3) %.1f%%, long run (+1 to +10) %.1f%%",
                              labels[g], 100 * sr, 100 * lr))
  }
  paste(lines, collapse = "\n")
}

# Common look of all plots (as in plots_gaps_penalties.R)
my_theme <- theme_bw() +
  theme(panel.grid.minor   = element_blank(),
        panel.grid.major.x = element_blank(),
        panel.border       = element_blank(),
        axis.line          = element_line(colour = "black"),
        strip.background   = element_blank(),        # panel titles without a box
        strip.text         = element_text(size = 11),
        plot.title         = element_text(hjust = 0.5),
        legend.position    = "bottom")

# --------------------------------------------------------------------------
# Draw the plot (as plot_gap in plots_gaps_penalties.R)
#   groups = group codes in the order of the legend, e.g. c("F", "M")
#   Ribbon = 95% CI (30% transparent), line + filled points per group.
# --------------------------------------------------------------------------
plot_gap <- function(d, groups, label, title) {
  # Labels as factor, so the legend follows the order in groups
  d$label <- factor(labels[d$group], levels = labels[groups])
  cols    <- setNames(colours[groups],   labels[groups])
  ltys    <- setNames(linetypes[groups], labels[groups])

  p <- ggplot(d, aes(x = event, y = gap, colour = label, fill = label, linetype = label)) +
    geom_ribbon(aes(ymin = gap_lb, ymax = gap_ub), alpha = 0.3, colour = NA) +
    geom_line(linewidth = 0.8) +
    geom_point(shape = 20, size = 2) +                                   # filled points
    geom_hline(yintercept = 0, colour = "black") +                       # zero line
    geom_vline(xintercept = 0, colour = "black", linetype = "dashed") +  # birth
    scale_x_continuous(breaks = xmin:xmax) +
    # Labels and grid lines every y_step; round() avoids floating point errors
    scale_y_continuous(breaks = round(seq(y_min, y_max, y_step), 1),
                       expand = expansion(add = 0.01)) +
    coord_cartesian(ylim = c(y_min, y_max)) +
    scale_colour_manual(values = cols) +
    scale_fill_manual(values = cols) +
    scale_linetype_manual(values = ltys) +
    labs(x = x_label, y = y_label, colour = NULL, fill = NULL, linetype = NULL) +
    my_theme +
    theme(legend.key.width = unit(1.5, "cm"))     # long keys, as in the other plots

  # Title (only if switched on)
  if (show_title) {
    p <- p + ggtitle(title)
  }

  # Averages box in the upper right corner (only if switched on)
  if (show_averages) {
    p <- p + annotate("label", x = Inf, y = Inf, label = label,
                      hjust = 1, vjust = 1, size = 2.5, fill = "white")
  }
  p
}

# ==========================================================================
# The four plots
# ==========================================================================
suffix <- paste0("_m", abs(xmin), "to", xmax)       # "_m4to10"

for (pl in plots) {

  # Wife from the wives' file (sheet Finc), husband from the husbands' file (sheet Minc)
  d <- rbind(read_gap(pl$file_f, paste0("F", income), "F"),
             read_gap(pl$file_m, paste0("M", income), "M"))
  if (is.null(d)) next                               # no results for this couple type

  groups <- c("F", "M")
  label  <- avg_text(d, groups)                      # averages before cutting the window
  d <- d[d$event >= xmin & d$event <= xmax, ]        # keep the event window

  p <- plot_gap(d, groups, label, pl$title)
  ggsave(file.path(outputpfad, paste0("spouses_", income, "_", pl$name, suffix, ".pdf")),
         p, width = 8, height = 8 * 12.4 / 22.4)     # same aspect ratio as the other plots
}
