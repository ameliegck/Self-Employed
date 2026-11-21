################################################################################################
## 04_check_cc_coverage.R: childcare coverage (children under 3) by Kreis, treatment definition
## (expansion events 2008-2014, placebo years for control Kreise), maps and balance of Kreis-level
## controls around the (placebo) expansion event. Figures are saved to fig_dir (config.R).
################################################################################################
rm(list = ls())
gc()
#### Read in and merge
library(data.table)
library(ggplot2)

# Folders
source("config.R")   # sets data_dir, clean_dir, fig_dir (copy config_template.R to config.R)
in_dir   <- clean_dir
shp_dir  <- file.path(data_dir, "Regionaldaten", "vg250_2020")
out_dir  <- fig_dir     # folder for the figures
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

# Colours
col_blue <- "#2E6DB4"   # control / never-treated Kreise and single-colour plots
col_red  <- "#CB181D"   # treated Kreise

# Read the codes as text, so leading zeros stay (e.g. "01001")
gem <- fread(file.path(in_dir, "gemeindecharakteristika.csv"),
             colClasses = list(character = c("ef7", "kreis")))
krs <- fread(file.path(in_dir, "kreis_2020.csv"),
             colClasses = list(character = c("ef7", "kreis", "kreis_2020")))

# Merge kreis_2020 back onto the Gemeinde rows (key: Gemeinde x year)
data <- merge(gem, krs[, .(ef7, jahr, kreis_2020)], by = c("ef7", "jahr"), all.x = TRUE)

# Checks: same number of rows, one row per Gemeinde and year, every row has kreis_2020
stopifnot(nrow(data) == nrow(gem),
          !anyDuplicated(data[, .(ef7, jahr)]),
          !anyNA(data$kreis_2020))

# Put kreis_2020 back next to kreis
setcolorder(data, c("ef7", "jahr", "kreis", "kreis_2020"))

setDT(data)

# create east dummy
data[, east := as.integer(substr(kreis_2020, 1, 2) >= "11")]


### bring on Kreis-Level
data_kreis <- unique(data[, .(kreis_2020, jahr, east, no_cc_03, kids_03, cc_rate_03,
                              births, bev_w2040, pop, svb_w, bev_w1865, selbst_01, etw_01,
                              urban)])

# Safety check: exactly one row per kreis_2020 x jahr
stopifnot(!anyDuplicated(data_kreis[, .(kreis_2020, jahr)]))

# more variables
data_kreis[, fert_rate     := births / bev_w2040]      # births per woman aged 20-40
data_kreis[, sh_w2040      := bev_w2040 / pop]         # population share of women aged 20-40
data_kreis[, empl_rate_fem := svb_w / bev_w1865]       # employed women (SV, place of residence) / women 18-65
data_kreis[, sh_selbst     := selbst_01 / etw_01]      # self-employed / all employed
data_kreis[, log_pop       := log(pop)]                # population (log)



# Denominator: children under 3 on 31.12. of the PREVIOUS year
# (same definition as the official Betreuungsquote and 01_childcare_coverage_treatment.R).
# Merge on jahr + 1 instead of shift(), so a missing year cannot shift values.
prev_pop <- data_kreis[, .(kreis_2020, jahr = jahr + 1, kids_03_prev = kids_03)]
data_kreis <- merge(data_kreis, prev_pop, by = c("kreis_2020", "jahr"), all.x = TRUE)

# Coverage rate as share (0-1)
data_kreis[, cc_coverage := no_cc_03 / kids_03_prev]
#data_kreis[, cc_coverage := no_childcare_03 / kids_03]


# Plausibility: coverage should lie between 0 and 1
print(summary(data_kreis$cc_coverage))
data_kreis[cc_coverage > 1, cc_coverage := 1]       


## Average coverage rate in West German Kreise, 2008 vs. 2014 (numbers for the paper)
# Unweighted: mean over Kreise. Weighted: by children under 3 (previous year),
# i.e. the coverage rate of West Germany as a whole.
avg_cov <- data_kreis[east == 0 & jahr %in% c(2008, 2014) & !is.na(cc_coverage),
                      .(n_kreise     = .N,
                        mean_cov     = round(mean(cc_coverage) * 100, 1),
                        weighted_cov = round(sum(no_cc_03) / sum(kids_03_prev) * 100, 1)),
                      by = jahr][order(jahr)]
print(avg_cov)
cat("Between 2008 and 2014, the coverage rate in West German counties rose from",
    avg_cov[jahr == 2008, mean_cov], "to", avg_cov[jahr == 2014, mean_cov],
    "percent on average.\n")


# Year-on-year change: absolute difference in coverage (not relative %)
prev_cov <- data_kreis[, .(kreis_2020, jahr = jahr + 1, cc_coverage_prev = cc_coverage)]
data_kreis <- merge(data_kreis, prev_cov, by = c("kreis_2020", "jahr"), all.x = TRUE)
data_kreis[, d_cov := cc_coverage - cc_coverage_prev]

# Event definition: increase of more than 5 percentage points, 2008-2014
event_threshold <- 0.05
event_years     <- 2008:2014
data_kreis[, event := as.integer(d_cov > event_threshold & jahr %in% event_years)]



# Sample for the figures: event years and non-missing change
data_west <- data_kreis[east == 0 & jahr %in% event_years & !is.na(d_cov)]
data_ost <- data_kreis[east == 1 & jahr %in% event_years & !is.na(d_cov)]

# Counts (paper reference: 2,268 changes, 132 events, 109 treated Kreise in the West)
cat("West: changes =", nrow(data_west),
    "| events =", sum(data_west$event),
    "| treated Kreise =", uniqueN(data_west[event == 1, kreis_2020]), "\n")
cat("East: changes =", nrow(data_ost),
    "| events =", sum(data_ost$event), "\n")

# Fig. A.2 / A.3: distribution of yearly changes, dashed line = threshold
# Bars in blue, no title, no box, text size 12; no title, no box, text size 12
p_hist <- ggplot(data_west, aes(x = d_cov)) +
  geom_histogram(breaks = seq(-0.05, 0.1, by = 0.005), fill = col_blue, color = "white", linewidth = 0.2) +
  geom_vline(xintercept = event_threshold, linetype = "dashed") +
  labs(x = "Change in Coverage", y = "Number of County-Year Observations") +
  theme_bw() +
  theme(panel.border = element_blank(),                  # no box around the plot
        axis.line    = element_line(color = "black"),    # keep x- and y-axis lines
        text         = element_text(size = 12),
        axis.text    = element_text(size = 12))
print(p_hist)
ggsave(file.path(out_dir, "hist_change_coverage_west.png"), p_hist, width = 7, height = 5, dpi = 300)


# Percentiles of the yearly changes (in percentage points)
q_cov <- quantile(data_west$d_cov, probs = c(0.01, 0.05, seq(0.1, 0.9, by = 0.1), 0.95, 0.99))
print(round(q_cov * 100, 2))

# Mean and median change
cat("Mean:", round(mean(data_west$d_cov) * 100, 2), "pp | Median:", round(median(data_west$d_cov) * 100, 2), "pp\n")

# Position of the threshold in the distribution
thr_pct <- ecdf(data_west$d_cov)(event_threshold) * 100
cat(sprintf("Threshold of %.0f pp lies at the %.1fth percentile: %d of %d county-years (%.1f%%) are above it.\n",
            event_threshold * 100, thr_pct, sum(data_west$d_cov > event_threshold),
            nrow(data_west), 100 - thr_pct))




## Year of first expansion event per Kreis (West only, as in the paper)
first_event <- data_west[event == 1,
                      .(first_year = min(jahr)), by = kreis_2020]

# Number of Kreise per first event year (all years 2008-2014 shown, also empty ones)
counts <- first_event[, .N, by = first_year]
counts <- merge(data.table(first_year = event_years), counts,
                by = "first_year", all.x = TRUE)
counts[is.na(N), N := 0]
print(counts)
cat("Treated Kreise (West):", nrow(first_event), "\n")

# Bar plot: number of Kreise by year of first expansion event
# ylim leaves room above the highest bar for the labels
# Count written above each bar
p_first <- ggplot(counts, aes(x = factor(first_year), y = N)) +
  geom_col(fill = col_blue, color = "white", linewidth = 0.2) +
  geom_text(aes(label = N), vjust = -0.5, size = 12 / .pt) +     # counts above bars, size 12
  scale_y_continuous(limits = c(0, max(counts$N) * 1.15)) +
  labs(x = "Year of First Expansion Event", y = "Number of Counties") +
  theme_bw() +
  theme(panel.border = element_blank(),                  # no box around the plot
        axis.line    = element_line(color = "black"),    # keep x- and y-axis lines
        text         = element_text(size = 12),
        axis.text    = element_text(size = 12))
print(p_first)
ggsave(file.path(out_dir, "bar_first_event_west.png"), p_first, width = 7, height = 5, dpi = 300)



## Plot: coverage around the first expansion event, treated vs. never-treated (West)
library(ggplot2)


# Treated: Kreise with at least one event; first event year = event time 0
first_event <- data_west[event == 1, .(first_year = min(jahr)), by = kreis_2020]
treated     <- merge(data_west, first_event, by = "kreis_2020")
treated[, rel_year := jahr - first_year]

# Control: Kreise that never had an event (change <= 5 pp in all years)
control <- data_west[!kreis_2020 %in% first_event$kreis_2020]

# Control: placebo event year, drawn at random from the distribution of the
# first event years in the treated group (set.seed -> same draw every run)
set.seed(1234)
placebo <- data.table(kreis_2020 = unique(control$kreis_2020))
placebo[, first_year := sample(first_event$first_year, .N, replace = TRUE)]

control <- merge(control, placebo, by = "kreis_2020")
control[, rel_year := jahr - first_year]

# Treated line: mean coverage (in %) per year relative to the event
line_t <- treated[rel_year %in% -5:5,
                  .(index = mean(cc_coverage * 100, na.rm = TRUE)), by = rel_year]
line_t[, group := paste0("Change > 5pp in one year")]

# Control line: mean coverage (in %) per year relative to the placebo event
line_c <- control[rel_year %in% -5:5,
                  .(index = mean(cc_coverage * 100, na.rm = TRUE)), by = rel_year]
line_c[, group := paste0("Change < 5pp in all years")]

plot_data <- rbind(line_t, line_c)

# Colours: treated red, control blue
cols <- setNames(c(col_red, col_blue), c(unique(line_t$group), unique(line_c$group)))

p_cov <- ggplot(plot_data, aes(x = rel_year, y = index, color = group)) +
  geom_line() +
  geom_point(shape = 18, size = 3) +
  geom_vline(xintercept = -0.5, color = col_red, linewidth = 0.8) +
  scale_x_continuous(breaks = -5:5) +
  scale_color_manual(values = cols) +
  labs(title = "Childcare provision (index 0-2), cut-off 5 pp",
       x = "Years from childcare expansion", y = "Index", color = NULL) +
  theme_bw() +
  theme(panel.grid = element_blank(),
        legend.position = c(0.8, 0.35),
        legend.background = element_rect(color = "black"))
print(p_cov)
ggsave(file.path(out_dir, "coverage_event_treated_control.png"), p_cov, width = 7, height = 5, dpi = 300)

## Plot: Kreis characteristics around the (placebo) expansion event, West
library(ggplot2)


# --- 2. Event year per Kreis: first event (treated) or placebo year (control) ---
# first_event and placebo come from the previous plot code
assign <- rbind(
  first_event[, .(kreis_2020, first_year,
                  group = paste0("Change > 5 in one year (n = ", .N, ")"))],
  placebo[, .(kreis_2020, first_year,
              group = paste0("Change < 5 in all years (n = ", .N, ")"))])

kp <- merge(data_west, assign, by = "kreis_2020")
kp[, rel_year := jahr - first_year]
kp <- kp[rel_year %in% -5:5]

# GDP per capita (Kreis level, EUR) from the Gemeinde data, added to the plot data
bip <- unique(data[, .(kreis_2020, jahr, bip_pc)])
stopifnot(!anyDuplicated(bip[, .(kreis_2020, jahr)]))
kp <- merge(kp, bip, by = c("kreis_2020", "jahr"), all.x = TRUE)

# --- 3. Mean and 95% CI per group, relative year and outcome ---
# Named vector: name = variable in kp, value = panel title (order = order of panels)
outcomes <- c(fert_rate     = "Fertility Rate",
              sh_w2040      = "Share of Women Aged 20-40",
              sh_selbst     = "Share Self-Employed",
              empl_rate_fem = "Female Employment Rate",
              log_pop       = "Population (Log)",
              bip_pc        = "GDP per Capita")

long <- melt(kp, id.vars = c("kreis_2020", "group", "rel_year"),
             measure.vars = names(outcomes), variable.factor = FALSE)
est <- long[!is.na(value) & is.finite(value),
            .(mean = mean(value), se = sd(value) / sqrt(.N)),
            by = .(group, rel_year, variable)]
est[, ci_l95 := mean - 1.96 * se]
est[, ci_u95 := mean + 1.96 * se]
est[, title := factor(outcomes[variable], levels = outcomes)]

# --- 4. Plot ---
cols <- setNames(c(col_blue, col_red),
                 c(grep("^Change <", unique(est$group), value = TRUE),
                   grep("^Change >", unique(est$group), value = TRUE)))

# Same style as histogram and bar plot: no box, axis lines, text size 12
p_char <- ggplot(est, aes(x = rel_year, y = mean, color = group, fill = group)) +
  geom_ribbon(aes(ymin = ci_l95, ymax = ci_u95), alpha = 0.2, color = NA) +
  geom_line() +
  geom_point(size = 1.5) +
  geom_vline(xintercept = -0.5, color = "grey40", linetype = "dashed") +
  facet_wrap(~ title, scales = "free_y", ncol = 3) +
  scale_x_continuous(breaks = -5:5) +
  scale_color_manual(values = cols) +
  scale_fill_manual(values = cols) +
  labs(x = "Years from Childcare Expansion", y = NULL, color = NULL, fill = NULL) +
  theme_bw() +
  theme(panel.border     = element_blank(),               # no box around the panels
        axis.line        = element_line(color = "black"), # keep x- and y-axis lines
        panel.grid.minor = element_blank(),
        strip.background = element_blank(),
        text             = element_text(size = 12),
        axis.text        = element_text(size = 12),
        strip.text       = element_text(size = 12),
        legend.position  = "bottom")
print(p_char)
ggsave(file.path(out_dir, "kreis_characteristics_event.png"), p_char, width = 11, height = 7, dpi = 300)

################################################################################################
## Controls around the (placebo) expansion event, treated vs. control Kreise (West)
## - Uses ALL years of the Kreis panel (2002-2018), not only 2008-2014 as in the plot
##   "kreis_characteristics_event" above, so every Kreis can have up to 5 years before and
##   after its (placebo) event.
## - Treated / control Kreise and event years are the same as above (first_event, placebo).
## - Count variables are scaled (per inhabitant, share of employed, ...), otherwise every
##   plot would only show that treated Kreise are bigger. Rates/shares are used as in the file.
################################################################################################

# --- 1. Kreis x year panel with all Kreis-level variables of the file ---
# All variables except the Hebesaetze are identical for all Gemeinden of a Kreis and year
kc_vars <- setdiff(names(data), c("ef7", "jahr", "kreis", "kreis_2020", "east",
                                  "heb_grst_a", "heb_grst_b", "heb_gewst"))
kc <- unique(data[, c("kreis_2020", "jahr", kc_vars), with = FALSE])
stopifnot(!anyDuplicated(kc[, .(kreis_2020, jahr)]))   # one row per Kreis and year

# Hebesaetze are on Gemeinde level: simple (unweighted) mean over the Gemeinden of the Kreis
# (the file has no Gemeinde population for weights; pop is the Kreis population)
heb <- data[, .(heb_grst_a = mean(heb_grst_a, na.rm = TRUE),
                heb_grst_b = mean(heb_grst_b, na.rm = TRUE),
                heb_gewst  = mean(heb_gewst,  na.rm = TRUE)),
            by = .(kreis_2020, jahr)]
kc <- merge(kc, heb, by = c("kreis_2020", "jahr"), all.x = TRUE)

# --- 2. Scaled control variables ---
# Demography
kc[, log_pop     := log(pop)]                              # population (log)
kc[, sh_w2040    := bev_w2040 / pop * 100]                 # women 20-40, % of population
kc[, sh_w65p     := bev_w65p / pop * 100]                  # women 65+ (grandmothers), % of population
kc[, fert_rate   := births / bev_w2040 * 1000]             # births per 1000 women 20-40
kc[, net_migr    := (in_kr_1850 - out_kr_1850) / pop * 1000] # net migration 18-50 over Kreis borders, per 1000 inh.
# Labour market
kc[, empl_rate_fem := svb_w / bev_w1865 * 100]             # female SV-employees (residence) / women 18-65, %
kc[, unemp_pc      := unemployed / pop * 100]              # unemployed per 100 inhabitants
kc[, sh_selbst     := selbst_01 / etw_01 * 100]            # self-employed, % of all employed
# Economy and public finances (per inhabitant)
kc[, nl_pc     := nl_01 / pop * 1000]                      # establishments (Niederlassungen) per 1000 inhabitants
kc[, debt_pc   := debt / pop]                              # municipal debt per inhabitant
kc[, einn_pc   := einnahmen / pop]                         # municipal revenues per inhabitant (until 2014)
kc[, ausg_pc   := ausgaben / pop]                          # municipal expenditures per inhabitant (until 2014)
kc[, ausg_pers_pc := ausg_pers / pop]                      # municipal personnel expenditures per inhabitant (until 2014)
# Childcare
kc[, sh_cc_03_gt   := no_cc_03_gt / no_cc_03 * 100]        # full-time (7h+) children, % of children under 3 in care
kc[, paed_per_kid  := empl_paed / (kids_03 + kids_36) * 100] # Kita staff per 100 children under 6
# Politics: only federal election years -> carry the last election forward within the Kreis
# turnout, children < 3, density, sectors and childminders taken out of the list
setorder(kc, kreis_2020, jahr)
kc[, sh_cdu_lf  := nafill(as.numeric(sh_cdu),  type = "locf"), by = kreis_2020]

# --- 3. List of controls: variable, label, block (one figure per block), file name ---
ctrl <- as.data.table(rbind(
  c("log_pop",       "Population (Log)",                     "Demography",   "demography"),
  c("urban",         "Urban",                                "Demography",   "demography"),
  c("sh_w2040",      "Women 20-40 (% of Pop.)",              "Demography",   "demography"),
  c("sh_fem_2040",   "Female Share among 20-40",             "Demography",   "demography"),
  c("sh_w65p",       "Women 65+ (% of Pop.)",                "Demography",   "demography"),
  c("fert_rate",     "Births per 1000 Women 20-40",          "Demography",   "demography"),
  c("net_migr",      "Net Migration 18-50 (per 1000)",       "Demography",   "demography"),
  c("empl_rate_fem", "Female Employment Rate (%)",           "Labour Market", "labour"),
  c("unemp_pc",      "Unemployed per 100 Inhabitants",       "Labour Market", "labour"),
  c("sh_fem_ptime",  "Part-Time Share among Women",          "Labour Market", "labour"),
  c("sh_fem_acad",   "Academic Share among Women",           "Labour Market", "labour"),
  c("sh_foreign",    "Share Foreign Employees",              "Labour Market", "labour"),
  c("sh_selbst",     "Self-Employed (% of Employed)",        "Labour Market", "labour"),
  c("bip_pc",        "GDP per Capita",                       "Economy and Public Finances", "economy"),
  c("nl_pc",         "Establishments (per 1000)",            "Economy and Public Finances", "economy"),
  c("debt_pc",       "Municipal Debt per Capita",            "Economy and Public Finances", "economy"),
  c("einn_pc",       "Municipal Revenues per Capita",        "Economy and Public Finances", "economy"),
  c("ausg_pc",       "Municipal Expenditures per Capita",    "Economy and Public Finances", "economy"),
  c("ausg_pers_pc",  "Personnel Expenditures per Capita",    "Economy and Public Finances", "economy"),
  c("heb_grst_a",    "Hebesatz Grundsteuer A",               "Economy and Public Finances", "economy"),
  c("heb_grst_b",    "Hebesatz Grundsteuer B",               "Economy and Public Finances", "economy"),
  c("heb_gewst",     "Hebesatz Gewerbesteuer",               "Economy and Public Finances", "economy"),
  c("cc_rate_36",    "Childcare Rate Age 3-6",               "Childcare and Politics", "childcare_politics"),
  c("sh_cc_03_gt",   "Full-Time (% of U3 in Care)",          "Childcare and Politics", "childcare_politics"),
  c("paed_per_kid",  "Kita Staff per 100 Children < 6",      "Childcare and Politics", "childcare_politics"),
  c("sh_cdu_lf",     "CDU/CSU Share Last Federal Election",  "Childcare and Politics", "childcare_politics")
))
setnames(ctrl, c("var", "label", "block", "file"))

# All controls as numbers (urban is integer; melt needs one type)
kc[, (ctrl$var) := lapply(.SD, as.numeric), .SDcols = ctrl$var]

# --- 4. Treated / control Kreise with their (placebo) event year (from the code above) ---
n_t <- nrow(first_event)
n_c <- nrow(placebo)
grp <- rbind(first_event[, .(kreis_2020, first_year, treated = 1L)],
             placebo[,     .(kreis_2020, first_year, treated = 0L)])
# legend labels "Treated" / "Control" (numbers of Kreise printed to the console)
grp[, group := ifelse(treated == 1, "Treated", "Control")]
cat("Treated Kreise:", n_t, "| Control Kreise:", n_c, "\n")

# Merge on the full panel and build event time
kp2 <- merge(kc, grp, by = "kreis_2020")
kp2[, rel_year := jahr - first_year]
kp2 <- kp2[rel_year %in% -5:5]

# Long format: one row per Kreis, year and control
long2 <- melt(kp2, id.vars = c("kreis_2020", "treated", "group", "rel_year"),
              measure.vars = ctrl$var, variable.factor = FALSE)
long2 <- long2[is.finite(value)]            # drops missings and divisions by 0
long2 <- merge(long2, ctrl, by.x = "variable", by.y = "var")

# --- 5. Event plots: mean and 95% CI per group and year relative to the (placebo) event ---
est2 <- long2[, .(mean = mean(value), se = sd(value) / sqrt(.N), n = .N),
              by = .(block, file, label, group, rel_year)]
est2[, ci_l95 := mean - 1.96 * se]
est2[, ci_u95 := mean + 1.96 * se]
est2[, label := factor(label, levels = ctrl$label)]   # panel order as in the list

# Colours: control blue, treated red
cols2 <- c(Treated = col_red, Control = col_blue)

# One figure per block, same style as the plots above
for (f in unique(ctrl$file)) {
  d <- est2[file == f]
  n_panels <- uniqueN(d$label)
  p <- ggplot(d, aes(x = rel_year, y = mean, color = group, fill = group)) +
    geom_ribbon(aes(ymin = ci_l95, ymax = ci_u95), alpha = 0.2, color = NA) +
    geom_line() +
    geom_point(size = 1.5) +
    geom_vline(xintercept = -0.5, color = "grey40", linetype = "dashed") +
    facet_wrap(~ label, scales = "free_y", ncol = 4) +
    scale_x_continuous(breaks = -5:5) +
    scale_color_manual(values = cols2) +
    scale_fill_manual(values = cols2) +
    labs(title = d$block[1], x = "Years from Childcare Expansion", y = NULL,
         color = NULL, fill = NULL) +
    theme_bw() +
    theme(panel.border     = element_blank(),
          axis.line        = element_line(color = "black"),
          panel.grid.minor = element_blank(),
          strip.background = element_blank(),
          text             = element_text(size = 12),
          axis.text        = element_text(size = 10),
          strip.text       = element_text(size = 11),
          legend.position  = "bottom")
  print(p)
  # Height grows with the number of panel rows
  ggsave(file.path(out_dir, paste0("controls_event_", f, ".png")), p,
         width = 13, height = 2.8 * ceiling(n_panels / 4) + 1.2, dpi = 300)
}

# --- 6. All controls in one plot: standardized mean in the two years before the event ---
# (a) Per Kreis: mean of each control over t = -2 and t = -1
pre2 <- long2[rel_year %in% c(-2, -1),
              .(value = mean(value)), by = .(variable, block, label, kreis_2020, treated, group)]

# (b) Standardize each control over all Kreise (treated and control together): mean 0, sd 1
pre2[, z := (value - mean(value)) / sd(value), by = variable]

# (c) Mean and 95% CI of the standardized value per group
bal <- pre2[, .(mean = mean(z), se = sd(z) / sqrt(.N), n = .N),
            by = .(block, label, treated, group)]
bal[, ci_l95 := mean - 1.96 * se]
bal[, ci_u95 := mean + 1.96 * se]

# style as in the "Pre-Treatment Trends" coefficient plot: white background,
# axis lines left and bottom, light horizontal grid lines, line at 0, no group titles.
# The blocks of controls are separated by a slightly bigger gap (block_gap).

# y-position of every control: first control of the list on top, extra space between blocks
block_gap <- 0.8                                       # extra space between two blocks (1 = one row)
ypos <- data.table(label = ctrl$label, block = ctrl$block)
ypos[, block_id := rleid(block)]                       # 1, 1, ..., 2, 2, ... (block number)
ypos[, y := -(seq_len(.N) + (block_id - 1) * block_gap)]

# Common look of the two coefficient plots
theme_coef <- theme_classic(base_size = 12) +
  theme(panel.grid.major.y = element_line(color = "grey92", linewidth = 0.3),
        axis.text.y        = element_text(color = "black", size = 10),
        axis.text.x        = element_text(color = "black", size = 10),
        legend.position    = "bottom")
scale_y_coef <- scale_y_continuous(breaks = ypos$y, labels = ypos$label,
                                   expand = expansion(add = 0.7))

# Treated slightly above, control slightly below the row of each control
bal <- merge(bal, ypos[, .(label, y)], by = "label")
bal[, y_plot := y + ifelse(treated == 1, 0.18, -0.18)]

# Treated red, control blue (col_red / col_blue as always); line at 0 in grey, so it does not
# look like the treated group
p_bal <- ggplot(bal, aes(x = mean, y = y_plot, color = group)) +
  geom_vline(xintercept = 0, color = "grey40", linewidth = 0.4) +
  geom_linerange(aes(xmin = ci_l95, xmax = ci_u95), linewidth = 0.4) +
  geom_point(size = 1.8) +
  scale_y_coef +
  scale_color_manual(values = cols2) +
  labs(x = "Standardized Mean (t = -2 and -1)", y = NULL, color = NULL) +
  theme_coef
print(p_bal)
ggsave(file.path(out_dir, "controls_balance_pre_event.png"), p_bal,
       width = 7, height = 10, dpi = 300)

# (d) Difference treated - control (in SD) with 95% CI and t-test p-value
# SE of a difference in means: sqrt(var_T / n_T + var_C / n_C)
bal_test <- pre2[, .(diff_sd   = mean(z[treated == 1]) - mean(z[treated == 0]),
                     se_diff   = sqrt(var(z[treated == 1]) / sum(treated == 1) +
                                      var(z[treated == 0]) / sum(treated == 0)),
                     p_value   = tryCatch(t.test(z[treated == 1], z[treated == 0])$p.value,
                                          error = function(e) NA_real_),   # NA if a group is constant
                     n_treated = sum(treated == 1), n_control = sum(treated == 0)),
                 by = .(variable, block, label)]
bal_test[, ci_l95 := diff_sd - 1.96 * se_diff]
bal_test[, ci_u95 := diff_sd + 1.96 * se_diff]

# Table for the log / the paper (rounded copy, in the order of the list)
bal_tab <- bal_test[match(ctrl$var, variable),
                    .(variable, label, diff_sd = round(diff_sd, 3), ci_l95 = round(ci_l95, 3),
                      ci_u95 = round(ci_u95, 3), p_value = round(p_value, 3), n_treated, n_control)]
print(bal_tab)
fwrite(bal_tab, file.path(out_dir, "controls_balance_pre_event.csv"))

# (e) plot of the difference treated - control (in SD) with 95% CI
# same style and order as the balance plot (ypos, theme_coef);
# estimates in col_blue, red line (col_red) = no difference
bal_test <- merge(bal_test, ypos[, .(label, y)], by = "label")

p_diff <- ggplot(bal_test, aes(x = diff_sd, y = y)) +
  geom_vline(xintercept = 0, color = col_red, linewidth = 0.4) +
  geom_linerange(aes(xmin = ci_l95, xmax = ci_u95), color = col_blue, linewidth = 0.4) +
  geom_point(color = col_blue, size = 1.8) +
  scale_y_coef +
  labs(x = "Difference Treated - Control in SD (t = -2 and -1)", y = NULL) +
  theme_coef
print(p_diff)
ggsave(file.path(out_dir, "controls_balance_pre_event_diff.png"), p_diff,
       width = 7, height = 10, dpi = 300)


# ---- Maps as in Fig. 2: early childcare coverage (children < 3) by Kreis ----
library(sf)
library(ggplot2)
library(data.table)

# Shapefiles VG250 (BKG), territorial status 31.12.2020 (shp_dir and out_dir set at the top)

# GF == 4: land areas only (without lakes and coastal waters) -> 401 Kreise
krs <- st_read(file.path(shp_dir, "VG250_KRS.shp"), quiet = TRUE)
krs <- krs[krs$GF == 4, "AGS"]
lan <- st_read(file.path(shp_dir, "VG250_LAN.shp"), quiet = TRUE)
lan <- lan[lan$GF == 4, ]

map_years <- c(2008, 2010, 2012, 2014)

# Coverage classes and colors
brks <- c(0, .1, .15, .2, .25, .3, .4, .5, .6, 1)
cls_labs <- c("[0,.1]", "(.1,.15]", "(.15,.2]", "(.2,.25]", "(.25,.3]",
          "(.3,.4]", "(.4,.5]", "(.5,.6]", "(.6,1]")
pal  <- c("#F7FBFF", "#DEEBF7", "#C6DBEF", "#9ECAE1", "#6BAED6",
          "#4292C6", "#2171B5", "#08519C", "#08306B")
names(pal) <- cls_labs

# Every Kreis in every map year (missing coverage -> "No data")
map_df <- CJ(AGS = krs$AGS, jahr = map_years)
map_df <- merge(map_df, data_kreis[, .(AGS = kreis_2020, jahr, cc_coverage)],
                by = c("AGS", "jahr"), all.x = TRUE)

# Class of each Kreis-year (values above 1 go into the top class)
map_df[, cls := as.character(cut(pmin(cc_coverage, 1), brks, labels = cls_labs,
                                 include.lowest = TRUE, right = TRUE))]
map_df[is.na(cls), cls := "No data"]
map_df[, cls := factor(cls, levels = c(rev(cls_labs), "No data"))]

# Panel titles: "(a) 2008", "(b) 2010", ...
map_df[, panel := paste0("(", letters[match(jahr, map_years)], ") ", jahr)]

# Attach the geometries (sf object first, so the result stays an sf object)
map_sf <- merge(krs, map_df, by = "AGS")

# Map function: Kreise filled by class, Laender borders in black
plot_map <- function(d) {
  ggplot(d) +
    geom_sf(aes(fill = cls), colour = "grey45", linewidth = 0.12) +
    geom_sf(data = lan, fill = NA, colour = "black", linewidth = 0.45) +
    scale_fill_manual(values = c(pal, "No data" = "white"), drop = FALSE,
                      name = NULL) +
    theme_void(base_size = 14) +               # all text 14 (legend: 10, see below)
    theme(legend.position = "left", legend.justification = c(0, 0.05),
          legend.key.size = unit(0.32, "cm"), legend.text = element_text(size = 10),
          legend.key = element_rect(colour = "black", linewidth = 0.2),
          strip.text = element_text(size = 14, margin = margin(b = 6)),
          plot.background = element_rect(fill = "white", colour = NA))
}

# All four years in one figure: one row, four columns
p_both <- plot_map(map_sf) + facet_wrap(~ panel, nrow = 1) +
  theme(legend.position = "bottom", legend.justification = "center") + # legend below the row
  guides(fill = guide_legend(nrow = 1, reverse = TRUE))
print(p_both)
ggsave(file.path(out_dir, "coverage_maps_2008_2014.png"), p_both,
       width = 16, height = 6, dpi = 300)
ggsave(file.path(out_dir, "coverage_maps_2008_2014.pdf"), p_both,
       width = 16, height = 6)

# One map per year
for (y in map_years)
  ggsave(file.path(out_dir, paste0("map_coverage_", y, ".png")),
         plot_map(map_sf[map_sf$jahr == y, ]), width = 5, height = 7, dpi = 300)

p_2014 <- plot_map(map_sf[map_sf$jahr == 2014, ])
print(p_2014)


