# =============================================================================
# calibrate_from_hud.R
# Derives Riverbend's demographics and return rates from public HUD data for
# "typical" comparable CoCs, so they don't rest on a 139-person pilot.
#
# Comparable CoCs = HUD's "other urban / smaller city" group (the same peer
# rule as the author's HUD SPM benchmarking analysis). Each CoC counts equally: we take
# the MEAN of CoC-level shares, which describes a typical CoC rather than one
# dominated by the largest.
#
# Needs HUD's public PIT and SPM workbooks, saved as data/raw/pit.xlsx and
# data/raw/spm.xlsx (or set HUD_RAW_DIR). They are not included in this repo;
# data/hud_calibration.csv holds the values this script produced.
# Writes data/hud_calibration.csv, which 00_setup.R reads if it exists.
# This only needs to be rerun when HUD releases new data.
# =============================================================================

suppressPackageStartupMessages({library(readxl); library(dplyr); library(readr); library(stringr)})
hud <- Sys.getenv("HUD_RAW_DIR", "data/raw")

# Peer group, from the SPM file's CoC category (latest year).
spm24 <- read_excel(file.path(hud, "spm.xlsx"), sheet = "2024", col_names = FALSE,
                    col_types = "text", .name_repair = "minimal")
h <- ifelse(is.na(unlist(spm24[2, ])), unlist(spm24[1, ]), unlist(spm24[2, ]))
coc_col <- spm24[[which(h == "HUD CoC Number")]][-(1:2)]
cat_col <- spm24[[which(h == "AHAR Part 1 CoC Category")]][-(1:2)]
peers <- coc_col[!is.na(cat_col) & str_detect(cat_col, regex("other.*urban|smaller cities", TRUE))]

# ---- Demographics: 2024 PIT, adults ----------------------------------------------
pit <- read_excel(file.path(hud, "pit.xlsx"), sheet = "2024", .name_repair = "minimal")
pit <- pit[!is.na(pit[["CoC Number"]]) & pit[["CoC Number"]] %in% peers, ]
col <- function(x) suppressWarnings(as.numeric(pit[[paste0("Overall Homeless - ", x)]]))
adults <- as.numeric(pit[["Overall Homeless"]]) - col("Under 18")
share <- function(num, den) mean(num / den, na.rm = TRUE)

age <- c(`18-24` = share(col("Age 18 to 24"), adults),
         `25-34` = share(col("Age 25 to 34"), adults),
         `35-44` = share(col("Age 35 to 44"), adults),
         `45-54` = share(col("Age 45 to 54"), adults),
         `55-64` = share(col("Age 55 to 64"), adults),
         `65+`   = share(col("Over 64"), adults))
tot <- as.numeric(pit[["Overall Homeless"]])
other_gender <- rowSums(cbind(col("Transgender"), col("Gender Questioning"),
                              col("Culturally Specific Identity"), col("Different Identity"),
                              col("Non Binary"), col("More Than One Gender")), na.rm = TRUE)
gender <- c(Man = share(col("Man"), tot), Woman = share(col("Woman"), tot),
            `Another gender identity` = share(other_gender, tot))
# Race/ethnicity: Hispanic/Latina/e/o of any race as one group, then
# non-Hispanic single races and multiracial ("... Only" columns).
race <- c(White = share(col("White Only"), tot),
          `Hispanic/Latina/o` = share(col("Hispanic/Latina/e/o"), tot),
          Black = share(col("Black, African American, or African Only"), tot),
          `American Indian/Alaska Native` = share(col("American Indian, Alaska Native, or Indigenous Only"), tot),
          Multiracial = share(col("Multi-Racial Only"), tot),
          Other = share(rowSums(cbind(col("Asian or Asian American Only"),
                                      col("Native Hawaiian or Other Pacific Islander Only"),
                                      col("Middle Eastern or North African Only")), na.rm = TRUE), tot))

norm <- function(x) x / sum(x)
out <- bind_rows(
  tibble(group = "age", level = names(age), value = norm(age)),
  tibble(group = "gender", level = names(gender), value = norm(gender)),
  tibble(group = "race", level = names(race), value = norm(race)))

# ---- Returns: SPM 2, all project types, FY2022-2024 ------------------------------
ret <- lapply(as.character(2022:2024), function(y) {
  d <- read_excel(file.path(hud, "spm.xlsx"), sheet = y, col_names = FALSE,
                  col_types = "text", .name_repair = "minimal")
  h <- ifelse(is.na(unlist(d[2, ])), unlist(d[1, ]), unlist(d[2, ]))
  pick <- function(p) suppressWarnings(as.numeric(d[[max(which(str_detect(h, p)))]][-(1:2)]))  # last = "All"
  tibble(coc = d[[which(h == "HUD CoC Number")]][-(1:2)],
         r6 = pick("^Percent Returns in 6 mths"), r12 = pick("^Percent Returns in 12 mths"),
         r24 = pick("^Percent Returns in 24 mths"))
}) |> bind_rows() |> filter(coc %in% peers)

out <- bind_rows(out, tibble(
  group = "returns", level = c("6 months", "12 months", "24 months"),
  value = c(median(ret$r6, na.rm = TRUE), median(ret$r12, na.rm = TRUE),
            median(ret$r24, na.rm = TRUE))))

dir.create("data", showWarnings = FALSE)
write_csv(out, "data/hud_calibration.csv")
message("Peer CoCs: ", length(peers), ". Written data/hud_calibration.csv")
print(as.data.frame(mutate(out, value = round(value, 3))))
