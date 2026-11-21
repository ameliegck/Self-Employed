############################################################################
# plots_gaps_penalties.R
#
# Event-study gap plots (child penalties) for the results of 03_child_penalties.do:
#   (1) Female vs. male             -> rel_gap_<sample>.xlsx
#   (2) Married vs. single (F, M)   -> rel_gap_married_<sample>.xlsx and
#                                      rel_gap_single_<sample>.xlsx
# Each plot is made twice: event window -2 to 5 and -4 to 10.
#
# Look:
#   - colours: female orange #E6750A, male blue #2166AC; legend: Female first
#   - all labels (groups, axes) are set in one place under "Settings"
#   - married = main colour, solid line; single = lighter shade, dashed line
#   - filled points; y axis labels and grid lines every 0.2 (setting y_step)
#
# Female-only versions (list main_plots under "Settings"): same axes, colours
#   and size as the female vs. male plot, only the male line is left out.
#   File name: same as the female vs. male plot plus "_F", e.g.
#   gap_inc_DPreLaborInc_m4to10_F.pdf
#
# The results are read from results_dir (config.R). For each Excel file,
#   the first folder that contains it is used.
#
# Packages: readxl, ggplot2 (loaded and installed if needed via pacman)
############################################################################

# Load packages via pacman (installs them if missing)
if (!require("pacman")) install.packages("pacman")
pacman::p_load(readxl,       # read the Excel results
               ggplot2)      # all plots

# --------------------------------------------------------------------------
# Settings: labels, colours, switches
# --------------------------------------------------------------------------
# Labels of the lines in the legend. Change the text on the right side only.
labels <- c("F"         = "Female",
            "M"         = "Male",
            "F_married" = "Female (married)",
            "F_single"  = "Female (single)",
            "M_married" = "Male (married)",
            "M_single"  = "Male (single)")

# Axis labels
x_label <- "Event time around birth"
y_label <- "Earnings relative to t = \u22121"

# Main colour per gender (same as in the fertility plots)
col_female <- "#E6750A"   # main female colour (orange)
col_male   <- "#2166AC"   # main male colour (blue)

# Lighter version of a colour (same rule as the "lighter" shade in the
# fertility plots), used for the single groups
lighter <- function(col) colorRampPalette(c(col, "white"))(10)[4]

# Colour of each line. Overwrite single values here if wanted.
colours <- c("F"         = col_female,
             "M"         = col_male,
             "F_married" = col_female,
             "F_single"  = lighter(col_female),
             "M_married" = col_male,
             "M_single"  = lighter(col_male))

# Line type of each line (married solid, single dashed)
linetypes <- c("F"         = "solid",
               "M"         = "solid",
               "F_married" = "solid",
               "F_single"  = "longdash",
               "M_married" = "solid",
               "M_single"  = "longdash")

# Show the box with the short-run (+1 to +3) and long-run (+1 to +10)
# averages in the upper right corner of each plot? TRUE = yes, FALSE = no
show_averages <- TRUE

# Range of the y axis and distance between the y axis labels / grid lines
# (0.2 = a label and a line every 20%)
y_min  <- -1
y_max  <-  0.7
y_step <-  0.2

# Event windows: two versions of every plot
#   -2 to 5  -> file suffix "_m2to5"
#   -4 to 10 -> file suffix "_m4to10"
windows <- list(c(-2, 5), c(-4, 10))

# Samples and income types (same as in the do-file).
# Combinations without results are skipped automatically (file or sheet
# does not exist), e.g. DPreBusiInc only has total and business income.
samples      <- c("DSampleAll", "DPreEntrInc", "DPreBusiInc", "DPreSEInc", "DPreLaborInc")
income_types <- c("inc", "inc_labor_adj", "inc_labornet_adj", "inc_selfempl_adj",
                  "inc_busi_adj", "inc_entr_adj")

# plots (income type _ sample) that also get a female-only
# version "_F"
main_plots <- c("inc_DPreLaborInc",          # Child Penalties: Employed
                "inc_DPreEntrInc",           # Child Penalties: Self-Employed
                "inc_selfempl_adj_DSampleAll", # Child Penalties: Liberal Professionals
                "inc_busi_adj_DSampleAll",   # Child Penalties: Business Owners
                "inc_DPreSEInc",             # total income, main income liberal professions in t-1
                "inc_DPreBusiInc")           # total income, main income business in t-1

# --------------------------------------------------------------------------
# Paths
# --------------------------------------------------------------------------
# Folders with the Excel results. For each file the first folder that contains it is used.
source("config.R")   # sets results_dir and plots_dir (copy config_template.R to config.R)
ergebnisspfad <- results_dir   # one or more folders with the released Excel results
# Folder where the PDFs are saved (created if it does not exist)
outputpfad    <- file.path(plots_dir, "plots_gaps")
dir.create(outputpfad, showWarnings = FALSE, recursive = TRUE)

# ==========================================================================
# Helpers
# ==========================================================================
# --------------------------------------------------------------------------
# Read one sheet and add the group code (e.g. "F", "M_single").
# Returns NULL if the file or the sheet does not exist.
# --------------------------------------------------------------------------
read_gap <- function(file, sheet, group) {
  paths <- file.path(ergebnisspfad, file)              # file in each results folder
  paths <- paths[file.exists(paths)]                   # keep the folders that have it
  if (length(paths) == 0) return(NULL)                 # file missing in all folders
  path  <- paths[1]                                    # first folder with the file
  if (!(sheet %in% excel_sheets(path))) return(NULL)   # sheet missing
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
# Uses the full data (before the event window is cut), so the long-run
# average is the same in both plot versions.
# --------------------------------------------------------------------------
avg_text <- function(d, groups) {
  lines <- c()
  for (g in groups) {
    sr <- mean(d$gap[d$group == g & d$event >= 1 & d$event <= 3])
    lr <- mean(d$gap[d$group == g & d$event >= 1 & d$event <= 10])
    # Show as percent with one decimal, e.g. -0.233 -> "-23.3%"
    lines <- c(lines, sprintf("%s: short run (+1 to +3) %.1f%%, long run (+1 to +10) %.1f%%",
                              labels[g], 100 * sr, 100 * lr))
  }
  paste(lines, collapse = "\n")
}

# Common look of all plots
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
#   groups = group codes in the order of the legend, e.g. c("F", "M")
#   Ribbon = 95% CI (30% transparent), line + filled points per group.
# --------------------------------------------------------------------------
plot_gap <- function(d, groups, xmin, xmax, label) {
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
    theme(legend.key.width = unit(1.5, "cm"))     # long keys so the dashes are visible

  # Averages box in the upper right corner (only if switched on)
  if (show_averages) {
    p <- p + annotate("label", x = Inf, y = Inf, label = label,
                      hjust = 1, vjust = 1, size = 2.5, fill = "white")
  }
  p
}

# ==========================================================================
# Loop over the two event windows
# ==========================================================================
for (w in windows) {

  xmin   <- w[1]
  xmax   <- w[2]
  suffix <- paste0("_m", abs(xmin), "to", xmax)          # e.g. "_m2to5"

  # ========================================================================
  # (1) Female vs. male, by sample and income type
  # ========================================================================
  for (s in samples) {
    for (var in income_types) {

      file <- paste0("rel_gap_", s, ".xlsx")
      d <- rbind(read_gap(file, paste0("F", var), "F"),
                 read_gap(file, paste0("M", var), "M"))
      if (is.null(d)) next                              # no results for this combination

      groups  <- c("F", "M")
      label   <- avg_text(d, groups)                    # averages before cutting the window
      label_f <- avg_text(d, "F")                       # averages, female only (for the "_F" version)
      d <- d[d$event >= xmin & d$event <= xmax, ]       # keep the event window

      p <- plot_gap(d, groups, xmin, xmax, label)
      ggsave(file.path(outputpfad, paste0("gap_", var, "_", s, suffix, ".pdf")),
             p, width = 8, height = 8 * 12.4 / 22.4)    # same aspect ratio as before

      # female-only version
      # (same axes and size, only the male line is left out)
      if (paste0(var, "_", s) %in% main_plots) {
        p_f <- plot_gap(d[d$group == "F", ], "F", xmin, xmax, label_f)
        ggsave(file.path(outputpfad, paste0("gap_", var, "_", s, suffix, "_F.pdf")),
               p_f, width = 8, height = 8 * 12.4 / 22.4)
      }
    }
  }

  # ========================================================================
  # (2) Married vs. single, female and male, by sample and income type
  # ========================================================================
  for (s in samples) {
    for (var in income_types) {

      file_m <- paste0("rel_gap_married_", s, ".xlsx")
      file_s <- paste0("rel_gap_single_", s, ".xlsx")
      d <- rbind(read_gap(file_m, paste0("F", var), "F_married"),
                 read_gap(file_s, paste0("F", var), "F_single"),
                 read_gap(file_m, paste0("M", var), "M_married"),
                 read_gap(file_s, paste0("M", var), "M_single"))
      if (is.null(d)) next                              # no results for this combination

      groups <- c("F_married", "F_single", "M_married", "M_single")
      label  <- avg_text(d, groups)
      d <- d[d$event >= xmin & d$event <= xmax, ]       # same event window as plot (1)

      p <- plot_gap(d, groups, xmin, xmax, label)
      ggsave(file.path(outputpfad, paste0("gap_ms_", var, "_", s, suffix, ".pdf")),
             p, width = 8, height = 8 * 12.4 / 22.4)
    }
  }
}
