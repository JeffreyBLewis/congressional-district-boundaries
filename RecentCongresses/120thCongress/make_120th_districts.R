##
## Build GeoJson/<State>_120_to_120.geojson for the nine states whose
## congressional districts changed for the 2026 elections (120th Congress),
## from boundary files published by state government sources.
##
## Run from the repository root:
##
##   Rscript RecentCongresses/120thCongress/make_120th_districts.R
##
## Inputs are the files in RecentCongresses/120thCongress/sources (see the
## README.md in this folder for where each was retrieved).  Two Census
## Bureau files are downloaded on first use into CD120_CACHE (default: a
## temporary directory):
##
##   * tl_2020_39_tabblock20.zip -- 2020 census blocks for Ohio.  The Ohio
##     Redistricting Commission published its adopted plan only as a block
##     assignment file, so Ohio's districts are dissolved from blocks.
##   * cb_2024_us_state_500k.zip -- the cartographic-boundary state outlines
##     that the 115th-119th Congress shapes in this collection are drawn
##     inside.  State-published plans extend offshore (to the three-mile
##     limit, or to the international boundary in Lake Erie); with
##     CLIP_TO_SHORELINE they are trimmed to the same shoreline as the
##     earlier Congresses.  Set CLIP_TO_SHORELINE=FALSE in the environment
##     to keep the state files' full extent instead.
##
suppressPackageStartupMessages({
  library(sf)
  library(dplyr)
  library(purrr)
  library(readxl)
})

sf_use_s2(FALSE)

SRC_DIR   <- "RecentCongresses/120thCongress/sources"
OUT_DIR   <- "GeoJson"
CACHE_DIR <- Sys.getenv("CD120_CACHE", unset = tempdir())
CLIP_TO_SHORELINE <- as.logical(Sys.getenv("CLIP_TO_SHORELINE", unset = "TRUE"))
CONGRESS  <- 120
RETRIEVED <- "2026-12-29"

dir.create(CACHE_DIR, showWarnings = FALSE, recursive = TRUE)

cached_download <- function(url) {
  fn <- file.path(CACHE_DIR, basename(url))
  if (!file.exists(fn)) {
    options(timeout = 3600)
    download.file(url, fn, mode = "wb", quiet = TRUE)
  }
  fn
}

## Read the single shapefile found inside a zip archive.
read_zipped_shp <- function(zipfn) {
  td <- tempfile("shp")
  dir.create(td)
  unzip(zipfn, exdir = td)
  shp <- list.files(td, pattern = "\\.shp$", recursive = TRUE, full.names = TRUE)
  shp <- shp[!grepl("__MACOSX", shp)]
  stopifnot(length(shp) == 1)
  st_read(shp, quiet = TRUE)
}

src <- function(fn) file.path(SRC_DIR, fn)

## Ohio: dissolve 2020 census blocks using the Commission's block assignments.
read_ohio <- function() {
  td <- tempfile("oh")
  dir.create(td)
  unzip(src("OH_Redistricting_Commission_2025-10-31_adopted_plan.zip"), exdir = td)
  baf <- read_excel(list.files(td, pattern = "BAF\\.xlsx$", full.names = TRUE),
                    col_types = "text") |>
    setNames(c("GEOID20", "DISTRICT"))
  blocks <- read_zipped_shp(cached_download(
    "https://www2.census.gov/geo/tiger/TIGER2020/TABBLOCK20/tl_2020_39_tabblock20.zip"))
  stopifnot(nrow(baf) == nrow(blocks),
            !anyDuplicated(baf$GEOID20),
            setequal(baf$GEOID20, blocks$GEOID20))
  blocks |>
    select(GEOID20) |>
    left_join(baf, by = "GEOID20") |>
    group_by(DISTRICT) |>
    summarize(geometry = st_union(geometry), .groups = "drop")
}

##
## One row per state: where the plan comes from and how to read it.
##
plans <- tribble(
  ~statename,       ~statefp, ~district_col, ~clip, ~reader, ~law, ~source,
  "Alabama",        "01", "DISTRICT",   TRUE,
    \() st_read(src("AL_2023_CONG_LEGISLATIVE_PLAN.geojson"), quiet = TRUE),
    "Ala. Act 2023-563 (SB 5, 2023 2nd Special Session)",
    "Alabama Legislature Reapportionment Office, '2023 Alabama Congressional Plan' feature service (https://alabamaredistrictingplans-algeohub.hub.arcgis.com)",
  "California",     "06", "DISTRICT",   TRUE,
    \() read_zipped_shp(src("CA_AB604.zip")),
    "AB 604 (Stats. 2025, ch. 96), adopted by Proposition 50 (Nov. 4, 2025)",
    "California Legislature, AB 604 district shapefile (https://selc.senate.ca.gov/node/1171)",
  "Florida",        "12", "DISTRICT",   TRUE,
    \() read_zipped_shp(src("FL_EOGPCRP2026.zip")),
    "HB 1-D (2026 Special Session D), ch. 2026-229, Laws of Fla.; plan EOGPCRP2026",
    "Florida Senate, plan EOGPCRP2026 shapefile (https://www.flsenate.gov/Session/Redistricting/Congressional)",
  "Louisiana",      "22", "DISTRICT_I", TRUE,
    \() read_zipped_shp(src("LA_Act_2_2026_RS_Shapefile.zip")),
    "La. Act 2 (SB 121), 2026 Regular Session",
    "Louisiana Legislature, Act 2 (2026 RS) shapefile (https://redist.legis.la.gov)",
  "North Carolina", "37", "DISTRICT",   TRUE,
    \() read_zipped_shp(src("NC_SL_2025-95_Shapefile.zip")),
    "N.C. Session Law 2025-95 (SB 249)",
    "North Carolina General Assembly, SL 2025-95 shapefile (https://www.ncleg.gov/Redistricting)",
  "Ohio",           "39", "DISTRICT",   TRUE,
    read_ohio,
    "Congressional district plan adopted by the Ohio Redistricting Commission, Oct. 31, 2025",
    "Ohio Redistricting Commission block assignment file (https://redistricting.ohio.gov/maps) dissolved over 2020 Census TIGER/Line blocks",
  "Tennessee",      "47", "DISTRICT",   FALSE,
    \() st_read(src("TN_TNMap_congressional_districts_2026.geojson"), quiet = TRUE),
    "Tenn. Pub. Ch. 3 (HB 7003 / SB 7004), 114th General Assembly, 2nd Extraordinary Session (2026)",
    "State of Tennessee STS-GIS (TNMap), LEGISLATIVE_DISTRICTS/MapServer/2 (https://tnmap.tn.gov)",
  "Texas",          "48", "District",   TRUE,
    \() read_zipped_shp(src("TX_PLANC2333.zip")),
    "HB 4, 89th Tex. Leg., 2nd Called Session (2025); PLANC2333",
    "Texas Legislative Council, PLANC2333 shapefile (https://data.capitol.texas.gov/dataset/planc2333)",
  "Utah",           "49", "DISTRICT",   FALSE,
    \() st_read(src("UT_UGRC_us_congress_districts_2026_to_2032.geojson"), quiet = TRUE),
    "Court-ordered plan, League of Women Voters of Utah v. Utah State Legislature (Utah 3d Dist. Ct., Nov. 10, 2025)",
    "Utah Geospatial Resource Center, SGID 'Utah US Congress Districts 2026 to 2032' (https://gis.utah.gov/products/sgid/political/us-congressional-districts/)"
)

state_outlines <- if (CLIP_TO_SHORELINE) {
  read_zipped_shp(cached_download(
    "https://www2.census.gov/geo/tiger/GENZ2024/shp/cb_2024_us_state_500k.zip")) |>
    st_transform("EPSG:4269") |>
    st_make_valid()
}

## Where a detailed state boundary weaves across the generalized Census
## outline, clipping leaves specks of a district detached from the rest of it.
## Drop detached parts smaller than MIN_PART_M2 (one hectare).
MIN_PART_M2 <- 1e4
drop_slivers <- function(d) {
  parts <- d |>
    st_collection_extract("POLYGON") |>
    st_cast("MULTIPOLYGON") |>
    st_cast("POLYGON", warn = FALSE)
  keep <- as.numeric(st_area(st_transform(parts, "EPSG:5070"))) >= MIN_PART_M2
  message("   dropped ", sum(!keep), " clipping slivers totalling ",
          round(sum(as.numeric(st_area(st_transform(parts[!keep, ], "EPSG:5070")))) / 1e4, 1), " ha")
  parts[keep, ] |>
    group_by(district) |>
    summarize(geometry = st_union(geometry), .groups = "drop") |>
    arrange(district)
}

## Keep only polygonal pieces and return POLYGON where there is one part.
as_simplest_polygon <- function(sfc) {
  crs <- st_crs(sfc)
  st_sfc(map(sfc, function(g) {
    if (!inherits(g, c("POLYGON", "MULTIPOLYGON"))) {
      ## e.g. a GEOMETRYCOLLECTION holding stray lines or points along with polygons
      g <- st_union(st_collection_extract(st_sfc(g, crs = crs), "POLYGON"))[[1]]
    }
    if (inherits(g, "MULTIPOLYGON") && length(g) == 1) g <- st_polygon(g[[1]])
    g
  }), crs = crs)
}

make_state <- function(statename, statefp, district_col, clip, reader, law, source) {
  message("== ", statename)
  raw <- reader()
  d <- raw |>
    transmute(district = as.numeric(.data[[district_col]])) |>
    st_transform("EPSG:4269") |>
    st_make_valid() |>
    group_by(district) |>
    summarize(geometry = st_union(geometry), .groups = "drop") |>
    arrange(district)
  stopifnot(!anyNA(d$district), d$district == seq_len(nrow(d)))

  clipped <- clip && CLIP_TO_SHORELINE
  if (clipped) {
    outline <- state_outlines |> filter(STATEFP == statefp) |> st_geometry()
    d <- suppressWarnings(suppressMessages(st_intersection(d, outline))) |>
      drop_slivers()
  }

  ## Coordinates are stored to 6 decimal places, as in the Census-derived files.
  geom <- d |>
    st_geometry() |>
    st_set_precision(1e6) |>
    st_make_valid() |>
    as_simplest_polygon()

  note <- paste0("From ", source, ", retrieved ", RETRIEVED, ".",
                 if (clipped) " Clipped to the shoreline of the Census cb_2024_us_state_500k state outline." else "")

  out <- st_sf(
    statename  = statename,
    district   = d$district,
    startcong  = as.numeric(CONGRESS),
    endcong    = as.numeric(CONGRESS),
    id         = sprintf("%03i%03i%03i%03i", as.integer(statefp), CONGRESS, CONGRESS,
                         as.integer(d$district)),
    districtsi = "",
    county     = "",
    page       = "",
    law        = law,
    note       = note,
    bestdec    = "",
    finalnote  = "",
    rnote      = "",
    lastchange = format(Sys.time(), "%Y-%m-%d %H:%M:%OS6"),
    fromcounty = "",
    statefp    = statefp,
    geometry   = geom
  )

  fn <- file.path(OUT_DIR, sprintf("%s_%03i_to_%03i.geojson", statename, CONGRESS, CONGRESS))
  st_write(out, fn, driver = "GeoJSON", delete_dsn = TRUE, quiet = TRUE,
           layer_options = "COORDINATE_PRECISION=6")
  message("   wrote ", fn, " (", nrow(out), " districts)")
  fn
}

only <- commandArgs(TRUE)
if (length(only) > 0) plans <- filter(plans, statename %in% only)
written <- pmap_chr(plans, make_state)
