################################################################################
# 01. Beaver-pond density models (valley bottoms)
#
# Reproduces: Results summary statistics, Table 2, Appendix S4, the VIF and
# collinearity checks (Methods/Results), and Figure 4.
#
# Input:  data/valley_bottom_model_data.csv
# Output: output/tables/ and output/figures/
#
################################################################################

library(dplyr)       # data organization
library(AICcmodavg)  # AICc model selection and model averaging
library(ggplot2)     # plotting
library(cowplot)     # Figure 4 panels

tab_dir <- "output/tables"
fig_dir <- "output/figures"
dir.create(tab_dir, showWarnings = FALSE, recursive = TRUE)
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)


# Data corrections -------------------------------------------------------------

vb_raw <- read.csv("data/valley_bottom_model_data.csv")

# Nine valley bottoms are in the file twice: the valley bottom plus a ~17-25 m2 sliver
# with the same uRCA (same ponds and covariates). Keep the valley bottom (larger RCA area).
vb_raw$row <- seq_len(nrow(vb_raw))
vb <- vb_raw[order(vb_raw$uRCA, -vb_raw$Area_km2_RCA), ]
vb <- vb[!duplicated(vb$uRCA), ]
vb <- vb[order(vb$row), ]                                    # 195 -> 186 valley bottoms

# uRCA 2231 burned in 2015, two years before the 2017 imagery (was coded -1)
vb$Time_Since_Burn_min[vb$uRCA == 2231] <- 2

# Fires after the 2017 imagery (negative time since burn) count as unburned
post2017 <- !is.na(vb$Time_Since_Burn_min) & vb$Time_Since_Burn_min < 0
fire_cols <- c("Fire_Event_Area_Percent_of_uRCA", "BS1_AreaKm2", "BS2_AreaKm2", "BS3_AreaKm2", "BS4_AreaKm2")
for (v in fire_cols) vb[[v]][post2017] <- NA
vb$Time_Since_Burn_min[post2017] <- NA

# NetMap missing-value code
vb$FP_WIDTH_mean[vb$FP_WIDTH_mean == -9999] <- NA

# Burned = has a time since last burn
vb$burned <- !is.na(vb$Time_Since_Burn_min)

# Burn severity classes as % of the MTBS-classified area (the four classes sum to 100%)
class_total <- with(vb, BS1_AreaKm2 + BS2_AreaKm2 + BS3_AreaKm2 + BS4_AreaKm2)
class_total[!is.na(class_total) & class_total == 0] <- NA
vb$percent_severe_burn   <- 100 * vb$BS4_AreaKm2 / class_total
vb$percent_moderate_burn <- 100 * vb$BS3_AreaKm2 / class_total
vb$percent_mild_burn     <- 100 * vb$BS2_AreaKm2 / class_total
vb$percent_no_burn       <- 100 * vb$BS1_AreaKm2 / class_total   # reference class
sev_cols <- c("percent_severe_burn", "percent_moderate_burn", "percent_mild_burn", "percent_no_burn")
for (v in sev_cols) vb[[v]][!vb$burned] <- NA

# Response: high-confidence ponds per km2 of valley bottom
vb$dams_per_km2 <- vb$Dams_Per_Basin / vb$Area_km2_VB

burned_VB   <- vb[vb$burned, ]    # 87
unburned_VB <- vb[!vb$burned, ]   # 99


# Summary statistics (Results) -------------------------------------------------

stat_rows <- list()
add_stat <- function(name, value) stat_rows[[length(stat_rows) + 1]] <<- data.frame(statistic = name, value = value)
# Means, SDs, and a Welch t-test, burned vs unburned
ttest_stats <- function(var, label) {
  t <- t.test(burned_VB[[var]], unburned_VB[[var]])
  add_stat(paste(label, "burned mean"), mean(burned_VB[[var]], na.rm = TRUE))
  add_stat(paste(label, "burned SD"), sd(burned_VB[[var]], na.rm = TRUE))
  add_stat(paste(label, "unburned mean"), mean(unburned_VB[[var]], na.rm = TRUE))
  add_stat(paste(label, "unburned SD"), sd(unburned_VB[[var]], na.rm = TRUE))
  add_stat(paste(label, "t-test T"), unname(t$statistic))
  add_stat(paste(label, "t-test DF"), unname(t$parameter))
  add_stat(paste(label, "t-test p"), t$p.value)
}
add_stat("Rows in input file", nrow(vb_raw))
add_stat("Valley bottoms with HC ponds", nrow(vb))
add_stat("HC ponds", sum(vb$Dams_Per_Basin))
add_stat("Burned valley bottoms", nrow(burned_VB))
add_stat("Unburned valley bottoms", nrow(unburned_VB))
add_stat("Pond density mean (ponds/km2)", mean(vb$dams_per_km2))
add_stat("Pond density SD", sd(vb$dams_per_km2))
add_stat("Pond area mean (m2)", mean(vb$Pond_Area_m2_mean))
add_stat("Pond area SD", sd(vb$Pond_Area_m2_mean))
ttest_stats("Area_km2_VB", "Valley bottom area (km2)")
ttest_stats("dams_per_km2", "Pond density (ponds/km2)")
ttest_stats("Pond_Area_m2_mean", "Pond area (m2)")
add_stat("Time since burn mean (yr)", mean(burned_VB$Time_Since_Burn_min))
add_stat("Time since burn SD", sd(burned_VB$Time_Since_Burn_min))
add_stat("Percent of burned VBs burned in 2004 (TSB = 13)", 100 * mean(burned_VB$Time_Since_Burn_min == 13))
add_stat("Percent of burned VBs burned since 2003 (TSB <= 14)", 100 * mean(burned_VB$Time_Since_Burn_min <= 14))
# Burned valley bottoms with burn severity data (49)
sev <- burned_VB[!is.na(burned_VB$percent_severe_burn), ]
add_stat("Burned VBs with burn severity data", nrow(sev))
for (v in sev_cols) {
  add_stat(paste(v, "mean (% of classified area)"), mean(sev[[v]]))
  add_stat(paste(v, "SD"), sd(sev[[v]]))
  add_stat(paste(v, "max"), max(sev[[v]]))
}
for (v in c("percent_woody_cover", "BroadleafTree_2015_MEAN", "ConiferTree_2015_MEAN",
            "DeciduousShrub_2015_MEAN", "EvergreenShrub_2015_MEAN"))
  ttest_stats(v, v)
# Discussion: fire timing of the valley bottoms with severity data, and severe burn vs deciduous shrub
add_stat("Severity-data VBs: earliest fire year", 2017 - max(sev$Time_Since_Burn_min))
add_stat("Severity-data VBs: latest fire year", 2017 - min(sev$Time_Since_Burn_min))
add_stat("Severity-data VBs: percent burned in 2004", 100 * mean(sev$Time_Since_Burn_min == 13))
add_stat("Severity-data VBs: r(percent severe burn, deciduous shrub)",
         cor(sev$percent_severe_burn, sev$DeciduousShrub_2015_MEAN))
add_stat("Percent of burned VBs burned >= 10 years before imagery", 100 * mean(burned_VB$Time_Since_Burn_min >= 10))
add_stat("Severity-data VBs: percent burned >= 10 years before imagery", 100 * mean(sev$Time_Since_Burn_min >= 10))
summary_stats <- do.call(rbind, stat_rows)
write.csv(summary_stats, file.path(tab_dir, "summary_statistics.csv"), row.names = FALSE)


# Model selection (Table 2) ----------------------------------------------------

# Covariate groups (Table 1); percent no burn is the reference severity class
geo  <- c("GRADIENT_mean", "FP_WIDTH_mean", "Area_km2_VB", "SINUOSITY_mean",
          "STRM_ORDER_max", "WIDTH_M_mean", "DEPTH_M_mean", "ELEV_M_mean")
hyd  <- c("StrmPow_mean", "MEANANNCMS_mean")
fire <- c("Time_Since_Burn_min", "Fire_Event_Area_Percent_of_uRCA",
          "percent_severe_burn", "percent_moderate_burn", "percent_mild_burn")
veg  <- c("percent_woody_cover", "ConiferTree_2015_MEAN", "BroadleafTree_2015_MEAN",
          "DeciduousShrub_2015_MEAN", "EvergreenShrub_2015_MEAN", "Forb_2015_MEAN",
          "Graminoid_2015_MEAN", "tmLichenLight_2015_MEAN")

# Candidate models
cand_all <- list(
  global.vb.reduced = c(geo, hyd, fire, veg),
  netmap.vb         = c(geo, hyd),
  fire.vb           = fire,
  veg.vb            = veg,
  netmap.fire.vb    = c(geo, hyd, fire),
  veg.fire.vb       = c(fire, veg),
  netmap.veg.vb     = c(geo, hyd, veg),
  geo.fire.vb       = c(geo, fire),
  hydro.fire.vb     = c(hyd, fire),
  geo.veg.vb        = c(geo, veg),
  hydro.veg.vb      = c(hyd, veg))
# Fire covariates only exist for burned valley bottoms
cand_nofire <- cand_all[c("netmap.vb", "veg.vb", "netmap.veg.vb", "geo.veg.vb", "hydro.veg.vb")]

set_labels <- c(global.vb.reduced = "Global", netmap.vb = "Geomorphology, Hydrology",
                fire.vb = "Fire", veg.vb = "Vegetation",
                netmap.fire.vb = "Geomorphology, Hydrology, Fire", veg.fire.vb = "Fire, Vegetation",
                netmap.veg.vb = "Geomorphology, Hydrology, Vegetation", geo.fire.vb = "Geomorphology, Fire",
                hydro.fire.vb = "Hydrology, Fire", geo.veg.vb = "Geomorphology, Vegetation",
                hydro.veg.vb = "Hydrology, Vegetation")

# Fit every candidate model in a dataset to the same rows (complete cases for all
# covariates in that dataset's candidate set) so AICc values are comparable
fit_set <- function(dat, cand) {
  vars <- unique(unlist(cand))
  common <- dat[complete.cases(dat[, c("dams_per_km2", vars)]), ]
  fits <- lapply(cand, function(x)
    glm(as.formula(paste("dams_per_km2 ~", paste(x, collapse = " + "))), data = common))
  list(data = common, fits = fits)
}

# AICc table (AICcmodavg) with R2 and adjusted R2
selection_table <- function(fs, dataset) {
  at <- as.data.frame(aictab(cand.set = fs$fits, modnames = names(fs$fits), second.ord = TRUE))
  r2 <- t(sapply(fs$fits[at$Modnames], function(m) {
    s <- summary(lm(formula(m), data = model.frame(m)))
    c(R2 = s$r.squared, adj_R2 = s$adj.r.squared)
  }))
  data.frame(dataset = dataset, model = at$Modnames, covariate_set = unname(set_labels[at$Modnames]),
             n = sapply(fs$fits[at$Modnames], nobs), K = at$K, AICc = at$AICc,
             delta_AICc = at$Delta_AICc, weight = at$AICcWt,
             R2 = r2[, "R2"], adj_R2 = r2[, "adj_R2"], row.names = NULL)
}

# Three datasets: all (179 rows), burned (49), unburned (98)
sets <- list(
  "All catchments"      = fit_set(vb,          cand_nofire),
  "Burned catchments"   = fit_set(burned_VB,   cand_all),
  "Unburned catchments" = fit_set(unburned_VB, cand_nofire))

table2_all <- do.call(rbind, lapply(names(sets), function(s) selection_table(sets[[s]], s)))
write.csv(table2_all, file.path(tab_dir, "table2_model_selection_all_models.csv"), row.names = FALSE)

# Table 2 as presented: models with weight >= 0.01, plus the global model
table2 <- table2_all %>%
  filter(weight >= 0.01 | model == "global.vb.reduced") %>%
  transmute(dataset, covariate_set, R2 = round(R2, 2), adj_R2 = round(adj_R2, 2), AICc = round(AICc, 1),
            weight = round(weight, 2), K, n, model_averaging = weight >= 0.05)
write.csv(table2, file.path(tab_dir, "table2_model_selection.csv"), row.names = FALSE)

# Combined AICc weight of the burned-dataset models with wildfire covariates (Results)
fire_models <- names(cand_all)[sapply(cand_all, function(x) any(x %in% fire))]
cat("Combined AICc weight of wildfire models (burned):",
    round(sum(table2_all$weight[table2_all$dataset == "Burned catchments" &
                                table2_all$model %in% fire_models]), 3), "\n")


# Model averaging (Appendix S4) ------------------------------------------------

# Top models = AICc weight >= 0.05
top_models <- function(fs, dataset) {
  st <- selection_table(fs, dataset)
  fs$fits[st$model[st$weight >= 0.05]]
}
# Model-averaged estimate of one covariate across the top models that contain it
# (AICcmodavg::modavg; weights renormalized, revised unconditional SE, 90% CI)
avg_param <- function(top, p) {
  has <- sapply(top, function(m) p %in% names(coef(m)))
  ma <- modavg(cand.set = top[has], parm = p, modnames = names(top)[has],
               second.ord = TRUE, conf.level = 0.90)
  data.frame(parameter = p, estimate = ma$Mod.avg.beta, uncond_SE = ma$Uncond.SE,
             lower_90 = ma$Lower.CL, upper_90 = ma$Upper.CL, n_models = sum(has))
}
average_all <- function(top) {
  parms <- unique(unlist(lapply(top, function(m) names(coef(m))[-1])))
  res <- do.call(rbind, lapply(parms, function(p) avg_param(top, p)))
  res$important <- res$lower_90 > 0 | res$upper_90 < 0      # 90% CI excludes zero
  res
}
appendix_s4 <- do.call(rbind, lapply(names(sets), function(s) {
  top <- top_models(sets[[s]], s)
  res <- average_all(top)
  res$dataset <- s
  res$top_models <- paste(names(top), collapse = ", ")
  res
}))
appendix_s4 <- appendix_s4[, c("dataset", "parameter", "estimate", "uncond_SE", "lower_90",
                               "upper_90", "important", "n_models", "top_models")]
write.csv(appendix_s4, file.path(tab_dir, "appendix_s4_model_averaged_estimates.csv"), row.names = FALSE)


# Collinearity (Methods and Results) -------------------------------------------

# Variance inflation factors
vif_check <- function(dat, vars) {
  d <- dat[complete.cases(dat[, vars]), vars]
  sapply(vars, function(v) {
    r2 <- summary(lm(as.formula(paste(v, "~", paste(setdiff(vars, v), collapse = " + "))), data = d))$r.squared
    1 / (1 - r2)
  })
}
vifs <- rbind(
  data.frame(dataset = "Burned catchments (global model covariates)", parameter = c(geo, hyd, fire, veg),
             VIF = vif_check(sets[["Burned catchments"]]$data, c(geo, hyd, fire, veg))),
  data.frame(dataset = "All catchments (non-wildfire covariates)", parameter = c(geo, hyd, veg),
             VIF = vif_check(sets[["All catchments"]]$data, c(geo, hyd, veg))))
write.csv(vifs, file.path(tab_dir, "vif_check.csv"), row.names = FALSE)

# Largest VIF of the other covariates in every non-global model (all < 10)
max_other_vif <- max(unlist(lapply(names(sets), function(s) sapply(setdiff(names(sets[[s]]$fits), "global.vb.reduced"),
  function(nm) {
    v <- cand_all[[nm]]
    if (length(v) < 2) return(1)
    x <- vif_check(sets[[s]]$data, v)
    max(x[!names(x) %in% c("WIDTH_M_mean", "DEPTH_M_mean", "MEANANNCMS_mean")])
  }))))
cat("Max VIF of the other covariates, non-global models:", round(max_other_vif, 2), "\n")

# Sensitivity check: refit the burned models without stream width and depth
drop_wd <- function(x) setdiff(x, c("WIDTH_M_mean", "DEPTH_M_mean"))
fs_wd <- fit_set(burned_VB, lapply(cand_all, drop_wd))
sens_selection <- selection_table(fs_wd, "Burned catchments, no width or depth")
sens_estimates <- average_all(top_models(fs_wd, "Burned catchments, no width or depth"))
write.csv(sens_selection, file.path(tab_dir, "sensitivity_no_width_depth_model_selection.csv"), row.names = FALSE)
write.csv(sens_estimates, file.path(tab_dir, "sensitivity_no_width_depth_estimates.csv"), row.names = FALSE)


# Figure 4: model-averaged predictions, burned valley bottoms -----------------

burned_set <- sets[["Burned catchments"]]
burned_top <- top_models(burned_set, "Burned catchments")
# Other covariates are held at their medians in each panel
all_vars <- unique(unlist(cand_all[names(burned_top)]))
medians  <- sapply(burned_set$data[, all_vars], median)

# Predicted pond density along one covariate, averaged over the top models that contain it
# (AICcmodavg::modavgPred), with a 90% band
pred_line <- function(var, x) {
  has  <- sapply(burned_top, function(m) var %in% names(coef(m)))
  nd   <- as.data.frame(t(medians))[rep(1, length(x)), , drop = FALSE]
  nd[[var]] <- x
  p <- modavgPred(cand.set = burned_top[has], modnames = names(burned_top)[has], newdata = nd,
                  second.ord = TRUE, type = "response", conf.level = 0.90)$matrix.output
  data.frame(x = x, fit = p[, "mod.avg.pred"], lower = p[, "lower.CL"], upper = p[, "upper.CL"])
}

# Panels: every covariate in the highest-R2 top model, then important covariates not in it
fig4_imp  <- appendix_s4 %>% filter(dataset == "Burned catchments", important) %>% pull(parameter)
best_r2   <- names(burned_top)[which.max(sapply(burned_top, function(m)
  summary(lm(formula(m), data = model.frame(m)))$r.squared))]
fig4_vars <- c(cand_all[[best_r2]], setdiff(fig4_imp, cand_all[[best_r2]]))
fig4_labels <- c(GRADIENT_mean = "Gradient", FP_WIDTH_mean = "Floodplain Width (m)",
                 Area_km2_VB = "Valley Bottom Area (km\u00b2)", SINUOSITY_mean = "Sinuosity",
                 STRM_ORDER_max = "Stream Order", WIDTH_M_mean = "Stream Width (m)",
                 DEPTH_M_mean = "Stream Depth (m)", ELEV_M_mean = "Elevation (m)",
                 StrmPow_mean = "Stream Power", MEANANNCMS_mean = "Mean Annual Discharge (m\u00b3/s)",
                 Time_Since_Burn_min = "Years Since Last Burn",
                 Fire_Event_Area_Percent_of_uRCA = "Percent Burned",
                 percent_severe_burn = "Percent Severe Burn", percent_moderate_burn = "Percent Moderate Burn",
                 percent_mild_burn = "Percent Mild Burn", percent_woody_cover = "Percent Woody Cover",
                 ConiferTree_2015_MEAN = "Percent Conifer Tree", BroadleafTree_2015_MEAN = "Percent Broadleaf Tree",
                 DeciduousShrub_2015_MEAN = "Percent Deciduous Shrub",
                 EvergreenShrub_2015_MEAN = "Percent Evergreen Shrub", Forb_2015_MEAN = "Percent Forb",
                 Graminoid_2015_MEAN = "Percent Graminoid", tmLichenLight_2015_MEAN = "Percent Lichen")

# One panel per covariate: 90% band (blue if important), predictions at the observed
# values (points), and rug ticks at the observed values
fig4_panels <- lapply(fig4_vars, function(v) {
  obs  <- burned_set$data[[v]]
  band <- pred_line(v, seq(min(obs), max(obs), length.out = 100))
  pts  <- pred_line(v, obs)
  imp  <- v %in% fig4_imp
  ggplot(band, aes(x = x, y = fit)) +
    geom_ribbon(aes(ymin = lower, ymax = upper), fill = if (imp) "#3B7DD8" else "grey50", alpha = 0.35) +
    geom_point(data = pts, aes(x = x, y = fit), alpha = 0.6, size = 1.6) +
    geom_rug(data = data.frame(x = obs), aes(x = x), inherit.aes = FALSE,
             sides = "b", alpha = 0.5, length = unit(0.04, "npc")) +
    theme_bw(base_size = 17) +
    theme(axis.text = element_text(colour = "black", size = 13),
          axis.title = element_text(colour = "black", size = 15.5),
          aspect.ratio = 1,
          plot.margin = margin(34, 14, 6, 6)) +
    labs(x = paste0(fig4_labels[[v]], if (imp) " *" else ""), y = NULL)
})
fig4_grid <- plot_grid(plotlist = fig4_panels, labels = paste0("(", letters[seq_along(fig4_panels)], ")"),
                       label_size = 18, align = "hv", ncol = 4)
fig4_ylab <- ggdraw() + draw_label("Pond Density (ponds/km\u00b2)", angle = 90, size = 19)
fig4 <- plot_grid(fig4_ylab, fig4_grid, ncol = 2, rel_widths = c(0.03, 1))
ggsave(file.path(fig_dir, "figure4.jpeg"), fig4,
       width = 14, height = 17.5, units = "in", dpi = 600, bg = "white")

