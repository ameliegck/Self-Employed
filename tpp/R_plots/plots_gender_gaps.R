############################################################################
# plots_gender_gaps.R
#
# Gender gap plot: employed vs. the three self-employed groups.
# Same look as plots_gaps_penalties.R.
#
# Creates two files with the same plot, one without and one with 95%
# confidence bands:
#   gendergap_inc_empl_se_m4to10.pdf      (no confidence bands)
#   gendergap_inc_empl_se_m4to10_CI.pdf   (with confidence bands)
# Both have the same axes.
#
# Lines (total income, grouped by main income source in the pre-birth year):
#   DPreLaborInc = Employed                         main blue,      solid
#   DPreEntrInc  = Self-employed (all)              main orange,    solid
#   DPreSEInc    = Liberal professionals            lighter orange, dashed
#   DPreBusiInc  = Business owners                  darker orange,  dot-dash
# DPreEntrInc pools liberal professionals and business owners, so it gets
# the main orange colour.
#
# Gender gap at event time t (women - men, so a larger gap is more negative):
#
#   gender gap_t = (estimate_women_t - estimate_men_t) / counterfactual_women_t
#
#   estimate       = column "estimate" (actual - counterfactual, in levels)
#   counterfactual = column "Finc_c" in the women's sheet
#
# Example: -0.60 means that, relative to men, women's earnings fall by
# 60% of what women would have earned without a child.
#
# 95% confidence intervals:
#   - The standard error of each estimate is recovered from its 95% CI:
#       se = (upper CI - lower CI) / (2 * 1.96)
#   - Men and women are estimated separately on different people, so the
#     two estimates are treated as independent:
#       se_diff = sqrt(se_women^2 + se_men^2)
#   - CI = (estimate_women - estimate_men +/- 1.96 * se_diff) / counterfactual_women
#   - As in the gap_lb / gap_ub columns of the Excel files, the women's
#     counterfactual is treated as fixed (its own uncertainty is ignored).
#
# Data: rel_gap_<sample>.xlsx of 03_child_penalties.do, read from results_dir
# (config.R); for each Excel file the first folder that contains it is used.
# The CI columns may be called min95 / max95 or ci_l95 / ci_u95; both are accepted.
#
# Packages: readxl, ggplot2 (loaded and installed if needed via pacman)
############################################################################

# Load packages via pacman (installs them if missing)
if (!require("pacman")) install.packages("pacman")
pacman::p_load(readxl,       # read the Excel results
               ggplot2)      # all plots

# --------------------------------------------------------------------------
# Settings: labels, colours, line types
# --------------------------------------------------------------------------
# Lines: sample = label in the legend.
# Change the text on the right side only. The order here = order in the legend.
samples <- c("DPreLaborInc" = "Employed",
             "DPreEntrInc"  = "Self-employed (all)",
             "DPreSEInc"    = "Liberal professionals",
             "DPreBusiInc"  = "Business owners")

# Income type: total income (sheets "Finc" and "Minc")
income <- "inc"

# Axis labels
x_label <- "Event time around birth"
y_label <- "Gender gap (women \u2212 men)"   # longer titles get cut off at the plot edge

# Main colours (same as in the fertility and child penalty plots)
col_male   <- "#2166AC"   # main blue
col_female <- "#E6750A"   # main orange

# Darker / lighter version of a colour (same rule as in the fertility plots)
darker  <- function(col) colorRampPalette(c(col, "black"))(10)[3]
lighter <- function(col) colorRampPalette(c(col, "white"))(10)[4]

# Colour of each line (same order as in samples)
colours <- c("DPreLaborInc" = col_male,              # employed: main blue
             "DPreEntrInc"  = col_female,            # all self-employed: main orange
             "DPreSEInc"    = lighter(col_female),   # liberal professionals: lighter orange
             "DPreBusiInc"  = darker(col_female))    # business owners: darker orange

# Line type of each line
linetypes <- c("DPreLaborInc" = "solid",
               "DPreEntrInc"  = "solid",
               "DPreSEInc"    = "longdash",
               "DPreBusiInc"  = "dotdash")

# Point symbol (16 = filled circle, 20 = small filled circle, 17 = triangle)
point_shape <- 16

# Transparency of the confidence bands (0 = invisible, 1 = solid).
# Lower than in the child penalty plots, because four bands overlap.
ci_alpha <- 0.15

# Show the box with the short-run (+1 to +3) and long-run (+1 to +10)
# averages in the upper right corner? TRUE = yes, FALSE = no
show_averages <- TRUE

# Range of the y axis and distance between the y axis labels / grid lines.
# The gaps lie between about -0.70 and +0.12, the CIs between -0.71 and +0.35.
# The same range is used in both files.
y_min  <- -0.8
y_max  <-  0.4
y_step <-  0.2

# Event window
xmin <- -4
xmax <- 10

# --------------------------------------------------------------------------
# Paths
# --------------------------------------------------------------------------
# Folders with the Excel results. For each file the first folder that
# contains it is used.
source("config.R")   # sets results_dir and plots_dir (copy config_template.R to config.R)
ergebnisspfad <- results_dir   # one or more folders with the released Excel results
# Folder where the PDFs are saved (created if it does not exist)
outputpfad    <- file.path(plots_dir, "plots_gaps")
dir.create(outputpfad, showWarnings = FALSE, recursive = TRUE)

# ==========================================================================
# Helpers
# ==========================================================================
# --------------------------------------------------------------------------
# Compute the gender gap for one sample.
# Returns NULL (with a message) if the file or a sheet does not exist.
# --------------------------------------------------------------------------
read_gender_gap <- function(sample) {
  file  <- paste0("rel_gap_", sample, ".xlsx")
  paths <- file.path(ergebnisspfad, file)            # file in each results folder
  paths <- paths[file.exists(paths)]                 # keep the folders that have it
  if (length(paths) == 0) {
    message("File not found: ", file)
    return(NULL)
  }
  path   <- paths[1]                                 # first folder with the file
  sheets <- excel_sheets(path)
  if (!(paste0("F", income) %in% sheets) | !(paste0("M", income) %in% sheets)) {
    message("Sheets F", income, " / M", income, " not found in ", file)
    return(NULL)
  }

  f <- read_excel(path, sheet = paste0("F", income))    # women
  m <- read_excel(path, sheet = paste0("M", income))    # men

  # CI columns min95 / max95 -> ci_l95 / ci_u95
  names(f)[names(f) == "min95"] <- "ci_l95"
  names(f)[names(f) == "max95"] <- "ci_u95"
  names(m)[names(m) == "min95"] <- "ci_l95"
  names(m)[names(m) == "max95"] <- "ci_u95"

  d <- data.frame(event_time = f$event_time,
                  est_f      = f$estimate,
                  se_f       = (f$ci_u95 - f$ci_l95) / (2 * 1.96),  # women's standard error
                  cf_f       = f[[paste0("F", income, "_c")]])      # women's counterfactual
  d <- merge(d, data.frame(event_time = m$event_time,
                           est_m      = m$estimate,
                           se_m       = (m$ci_u95 - m$ci_l95) / (2 * 1.96)),  # men's standard error
             by = "event_time")

  diff    <- d$est_f - d$est_m                       # difference in levels (women - men)
  se_diff <- sqrt(d$se_f^2 + d$se_m^2)               # independent estimates

  d$gap    <- diff / d$cf_f                          # gender gap (women - men)
  d$gap_lb <- (diff - 1.96 * se_diff) / d$cf_f       # lower 95% bound
  d$gap_ub <- (diff + 1.96 * se_diff) / d$cf_f       # upper 95% bound
  d$event  <- d$event_time - 10                      # convert back to birth = 0
  d$sample <- sample
  d[, c("event", "gap", "gap_lb", "gap_ub", "sample")]
}

# --------------------------------------------------------------------------
# Text with the short-run and long-run averages (in percent), one line per group
#   short run = mean of gap over event +1 to +3
#   long run  = mean of gap over event +1 to +10
# --------------------------------------------------------------------------
avg_text <- function(d) {
  lines <- c()
  for (s in names(samples)) {
    if (!(s %in% d$sample)) next
    sr <- mean(d$gap[d$sample == s & d$event >= 1 & d$event <= 3])
    lr <- mean(d$gap[d$sample == s & d$event >= 1 & d$event <= 10])
    lines <- c(lines, sprintf("%s: short run (+1 to +3) %.1f%%, long run (+1 to +10) %.1f%%",
                              samples[[s]], 100 * sr, 100 * lr))
  }
  paste(lines, collapse = "\n")
}

# Common look of all plots (same as in the fertility and child penalty plots)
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
# Draw the plot
#   show_ci = TRUE: with 95% confidence bands, FALSE: without
# --------------------------------------------------------------------------
plot_gender_gap <- function(d, show_ci, label) {
  # Labels as factor, so the legend follows the order in samples
  d$label <- factor(samples[d$sample], levels = unname(samples))
  cols    <- setNames(colours[names(samples)],   unname(samples))
  ltys    <- setNames(linetypes[names(samples)], unname(samples))

  p <- ggplot(d, aes(x = event, y = gap, colour = label, fill = label, linetype = label))

  # 95% confidence bands (only in the CI version)
  if (show_ci) {
    p <- p + geom_ribbon(aes(ymin = gap_lb, ymax = gap_ub), alpha = ci_alpha, colour = NA)
  }

  p <- p +
    geom_line(linewidth = 0.8) +
    geom_point(shape = point_shape, size = 2) +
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
    theme(legend.key.width = unit(1.5, "cm"))     # long keys so the dashes are visible

  # Averages box in the upper right corner (only if switched on)
  if (show_averages) {
    p <- p + annotate("label", x = Inf, y = Inf, label = label,
                      hjust = 1, vjust = 1, size = 2.5, fill = "white")
  }
  p
}

# ==========================================================================
# Read the data
# ==========================================================================
d <- NULL
for (s in names(samples)) {
  d <- rbind(d, read_gender_gap(s))
}

# Averages on the full data (before the event window is cut)
label <- avg_text(d)

# Keep the event window
d <- d[d$event >= xmin & d$event <= xmax, ]

# ==========================================================================
# Two files: without and with confidence bands
# ==========================================================================
suffix <- paste0("_m", abs(xmin), "to", xmax)      # "_m4to10"

# (1) Without confidence bands
p <- plot_gender_gap(d, show_ci = FALSE, label)
ggsave(file.path(outputpfad, paste0("gendergap_", income, "_empl_se", suffix, ".pdf")),
       p, width = 8, height = 8 * 12.4 / 22.4)      # same aspect ratio as the other plots

# (2) With 95% confidence bands
p <- plot_gender_gap(d, show_ci = TRUE, label)
ggsave(file.path(outputpfad, paste0("gendergap_", income, "_empl_se", suffix, "_CI.pdf")),
       p, width = 8, height = 8 * 12.4 / 22.4)
