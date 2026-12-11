# The role of beavers in mediating wildfire effects on Arctic grayling in boreal Alaska

Data and R code to reproduce the analyses, tables, and figures in:

Samuel, W. T., K. D. Tape, A. C. Seitz, S. K. Panda, and J. A. Falke. The role of beavers in mediating wildfire effects on Arctic grayling in boreal Alaska. *Ecosphere* (accepted).

**Data release:** Samuel, W. T., K. D. Tape, A. C. Seitz, S. K. Panda, and J. A. Falke. 2026. Data and code for: The role of beavers in mediating wildfire effects on Arctic grayling in boreal Alaska. U.S. Geological Survey data release. https://doi.org/[DOI pending]

**Contact:** William T. Samuel, University of Alaska Fairbanks (wtsamuel@alaska.edu)

## Overview

We mapped beaver ponds from 2017 high-resolution satellite imagery across five Interior Alaska river basins (Chatanika, Chena, Salcha, and Goodpaster Rivers and Shaw Creek), modeled beaver-pond density in valley bottoms as a function of wildfire, geomorphology, hydrology, and vegetation, and summarized how beaver dams could limit Arctic grayling access to tributary habitat using a fish passage simulation.

This repository contains:

- the beaver pond dataset created for this study (points and traced polygons);
- the valley-bottom polygons used to summarize ponds and covariates;
- the model-ready tables used in the analyses;
- three R scripts that reproduce every table, figure, and statistic reported in the paper and its appendices.

Only high-confidence beaver ponds were used in the regression models (414 ponds in 186 valley bottoms). All 890 mapped ponds are included in the pond dataset with their confidence class.

## Reproducing the analysis

1. Open `CH1_Ecosphere_Data_Release.Rproj` in RStudio (scripts use paths relative to the project folder).
2. Install the packages: `install.packages(c("dplyr", "AICcmodavg", "ggplot2", "cowplot", "patchwork"))`.
3. Run the scripts in order:

| Script | Reproduces | Run time |
|---|---|---|
| `scripts/01_valley_bottom_models.R` | Results summary statistics, Table 2, Appendix S4, variance inflation factors and the collinearity sensitivity check, Figure 4 | ~1 min |
| `scripts/02_fish_passage.R` | Figure 5, tributary pond densities and percent burned, Table 3, tributary habitat loss at 20% passage | < 10 s |
| `scripts/03_grayling_thresholds.R` | Appendix S2 Table S1 and Figure S1 | < 5 s |

Outputs are written to `output/tables/` and `output/figures/`. Tested with R 4.5.3, dplyr 1.2.1, AICcmodavg 2.3.4, ggplot2 4.0.5, cowplot 1.2.0, and patchwork 1.3.2.

The spatial files (`beaver_ponds.gpkg`, `valley_bottoms.zip`) are not read by the scripts; they document where the ponds and valley bottoms are. They can be opened in R (`sf::st_read()`), QGIS, or ArcGIS.

## File list

```
README.md
CH1_Ecosphere_Data_Release.Rproj
data/
  beaver_ponds.gpkg                 Beaver pond points and polygons (spatial)
  beaver_ponds.csv                  Beaver pond points (table)
  valley_bottoms.zip                Valley-bottom polygons (contains valley_bottoms.gpkg)
  valley_bottom_model_data.csv      Model data for the valley-bottom regressions
  tributary_valley_bottoms.csv      Valley-bottom pieces by tributary, for Figure 5
  passage_habitat_by_huc12.csv      Fish passage simulation output by tributary
  grayling_observations.csv         Arctic grayling observations for the habitat thresholds
scripts/
  01_valley_bottom_models.R
  02_fish_passage.R
  03_grayling_thresholds.R
output/
  tables/                           Created by the scripts
  figures/                          Created by the scripts
```

| File | Description |
|---|---|
| `beaver_ponds.gpkg` | All 890 beaver ponds mapped from 2017 satellite imagery, as points at their mapped locations (layer `beaver_pond_points`), and the 898 pond outlines traced from the same imagery (layer `beaver_pond_polygons`). |
| `beaver_ponds.csv` | The same 890 pond points as a table, with projected coordinates and latitude/longitude. |
| `valley_bottoms.zip` | Zipped GeoPackage (`valley_bottoms.gpkg`, 77 MB unzipped) with the two valley-bottom layers used in the study, one polygon per valley bottom. |
| `valley_bottom_model_data.csv` | One row per valley bottom containing high-confidence ponds (195 rows; 186 valley bottoms after removing duplicate rows in script 01), with pond counts, wildfire, NetMap, and vegetation covariates. |
| `tributary_valley_bottoms.csv` | Valley-bottom pieces within each tributary sub-basin (HUC12), with pond counts and burn severity, used to calculate tributary pond density and percent burned (Figure 5). |
| `passage_habitat_by_huc12.csv` | Grayling habitat length in each tributary sub-basin at four dam passage probabilities, from the fish passage simulation (Figure 5, Table 3). |
| `grayling_observations.csv` | Stream reaches with Arctic grayling observations in the Yukon and Kuskokwim River basins, with NetMap gradient and mean annual flow (Appendix S2). |

## Spatial reference

All spatial data are in NAD83 / Alaska Albers (EPSG:3338), units in meters. `beaver_ponds.csv` also gives WGS 84 (EPSG:4326) latitude and longitude.

## Data dictionaries

Missing values are `NA` in all CSV files unless noted.

### beaver_ponds.gpkg, layer `beaver_pond_points`, and beaver_ponds.csv

Ponds were located and traced manually in ArcGIS from a 0.5-m true- and false-color satellite imagery composite (AKDNR 2017; see Data sources) by three surveyors. Each pond point marks the mapped pond location. For the valley-bottom analysis, points were snapped to the nearest NetMap stream edge (within 500 m) and assigned to the valley bottom containing the snapped location; the snapped coordinates and assigned valley bottom are given in `snapped_x`, `snapped_y`, and `urca`. In the regression models we used only ponds with `used_in_models` = TRUE.

| Column | Type | Description | Units / codes |
|---|---|---|---|
| `pond_uid` | integer | Unique pond identifier (1–890) | |
| `pond_number` | text | Pond number assigned by the surveyor. Not unique: numbers were reused by different surveyors, and numbers 133 and 169 each label two different ponds | |
| `surveyor` | text | Surveyor who mapped the pond | `EB` = Evan Brashear; `RA` = Rachel Allen |
| `x`, `y` | numeric | Mapped pond location (CSV only; the GeoPackage stores it as geometry) | m, EPSG:3338 |
| `longitude`, `latitude` | numeric | Mapped pond location (CSV only) | decimal degrees, EPSG:4326 |
| `confidence` | text | Surveyor confidence that the pond was created by beavers (criteria in the paper's Methods; examples in Appendix S1) | `high`, `low`, `not_beaver` |
| `condition` | text | Whether the pond held water in the imagery (not whether beavers were present) | `active` = holding water; `inactive` = no longer holding water |
| `dam_type` | text | Position of the dam relative to the stream. **Not used in any analysis.** | `main` = on the main stream channel; `side` = on a side channel; `off` = off-channel, on a wetland or channel next to the stream; `oxbow` = in an abandoned meander; `side_or_oxbow` = could not be distinguished |
| `survey_note` | text | Surveyor notes; `Error` marks points the surveyors flagged as mapping errors | NA = no note |
| `pond_area_m2` | numeric | Area of the traced pond polygon with the same pond number. For ponds 133 and 169, the area is that of the first polygon with that number, as in the analysis | m²; NA = no polygon |
| `fire_year` | integer | Year of the AICC fire perimeter containing the pond (AICC 2022; fires 1940–2021) | year; NA = not in a fire perimeter |
| `huc12` | text | 12-digit hydrologic unit code of the sub-basin containing the pond (USGS 2020) | |
| `huc12_name` | text | Sub-basin name | |
| `urca` | integer | Valley bottom (unique reach contributing area ID) containing the snapped pond location, in layer `valley_bottoms_cdm2` | NA = outside all valley bottoms |
| `snapped_x`, `snapped_y` | numeric | Pond location snapped to the nearest NetMap stream edge, used to assign valley bottoms | m, EPSG:3338 |
| `qa_flag` | text | Quality control result | `none`; `duplicate` = second entry of a pond mapped twice (7 ponds); `error` = flagged as a mapping error by the surveyors (25 ponds) |
| `used_in_models` | logical | TRUE if the pond was counted in the valley-bottom regression models: high confidence, `qa_flag` = `none`, and in one of the 186 modeled valley bottoms | TRUE/FALSE |

### beaver_ponds.gpkg, layer `beaver_pond_polygons`

| Column | Type | Description | Units |
|---|---|---|---|
| `pond_number` | text | Pond number; links to `pond_number` and `surveyor` in the pond points (not unique for ponds 133 and 169) | |
| `surveyor` | text | `EB` = Evan Brashear; `RA` = Rachel Allen | |
| `pond_area_m2` | numeric | Polygon area | m² |

### valley_bottoms.zip (valley_bottoms.gpkg)

Valley bottoms are the valley-floor portion of each NetMap reach contributing area (RCA), excluding hillslopes (paper Methods; Appendix S1: Figure S2). Two versions of the valley-bottom delineation were used, both derived from NetMap (Benda et al. 2007; Falke and Paul 2024):

- **`valley_bottoms_vb600`** (5,194 valley bottoms): the areas and covariates in `valley_bottom_model_data.csv` (`Area_km2_VB`) come from this layer.
- **`valley_bottoms_cdm2`** (5,200 valley bottoms; delineated on the NetMap stream network with ≥ 2 km² drainage area): ponds were assigned to valley bottoms with this layer (`urca` in the pond data and `Dams_Per_Basin` in the model data), and the tributary valley-bottom areas in `tributary_valley_bottoms.csv` come from it.

| Column | Type | Description | Units |
|---|---|---|---|
| `urca` | integer | Unique reach contributing area ID (one valley bottom per RCA) | |
| `area_km2` | numeric | Valley-bottom area | km² |

### valley_bottom_model_data.csv

One row per valley bottom with at least one high-confidence pond. The file is as exported from GIS; script 01 makes these corrections before analysis: removes 9 duplicate rows (a valley bottom plus a ~17–25 m² sliver with the same `uRCA`; the larger `Area_km2_RCA` is kept), sets `Time_Since_Burn_min` = 2 for uRCA 2231 (burned in 2015; coded −1 in error), treats fires after the 2017 imagery (negative `Time_Since_Burn_min`) as unburned, converts `FP_WIDTH_mean` = −9999 to NA, and calculates burn severity percentages and pond density.

| Column | Type | Description | Units / codes | Source |
|---|---|---|---|---|
| `uRCA` | integer | Unique reach contributing area (valley bottom) ID | | NetMap |
| `Area_km2_RCA` | numeric | Area of the reach contributing area polygon; used only to identify the 9 sliver duplicates | km² | NetMap |
| `Area_km2_VB` | numeric | Valley-bottom area (layer `valley_bottoms_vb600`); denominator of pond density and the "valley bottom area" covariate | km² | NetMap |
| `Dams_Per_Basin` | integer | Number of high-confidence ponds in the valley bottom (after removing duplicates and errors) | ponds | This study |
| `Pond_Area_m2_mean` | numeric | Mean area of those ponds | m² | This study |
| `Time_Since_Burn_min` | integer | Years from the most recent fire at the valley bottom's ponds to the 2017 imagery (2017 − fire year) | years; NA = unburned; negative = fire after 2017 | AICC 2022 |
| `Fire_Event_Area_Percent_of_uRCA` | numeric | Percent of the reach contributing area burned ("Percent Burned", Table 1) | %; NA = unburned | AICC 2022 |
| `BS1_AreaKm2` | numeric | Area classified as unburned to low severity (MTBS class 1; "no burn") | km²; NA = no MTBS data | MTBS 2022 |
| `BS2_AreaKm2` | numeric | Area classified as low severity (MTBS class 2; "mild burn") | km²; NA = no MTBS data | MTBS 2022 |
| `BS3_AreaKm2` | numeric | Area classified as moderate severity (MTBS class 3; "moderate burn") | km²; NA = no MTBS data | MTBS 2022 |
| `BS4_AreaKm2` | numeric | Area classified as high severity (MTBS class 4; "severe burn") | km²; NA = no MTBS data | MTBS 2022 |
| `GRADIENT_mean` | numeric | Mean stream gradient | proportion (m/m) | NetMap |
| `FP_WIDTH_mean` | numeric | Mean floodplain width | m; −9999 = missing | NetMap |
| `SINUOSITY_mean` | numeric | Mean stream sinuosity | ratio (channel length / valley length) | NetMap |
| `STRM_ORDER_max` | integer | Maximum stream order | Strahler order | NetMap |
| `WIDTH_M_mean` | numeric | Mean stream width | m | NetMap |
| `DEPTH_M_mean` | numeric | Mean stream depth | m | NetMap |
| `ELEV_M_mean` | numeric | Mean elevation | m | NetMap |
| `StrmPow_mean` | numeric | Mean stream power, calculated by NetMap as ρgQS (water density × gravity × discharge × channel gradient) | W/m | NetMap |
| `MEANANNCMS_mean` | numeric | Mean annual discharge | m³/s | NetMap |
| `percent_woody_cover` | numeric | Sum of mean percent foliar cover of willow shrubs, alder, birch trees, birch shrubs, white spruce, black spruce, and bog blueberry (10-m foliar cover maps) | % | Nawrocki et al. 2021 |
| `ConiferTree_2015_MEAN` | numeric | Mean conifer tree top cover, 2015 | % | Macander and Nelson 2022 |
| `BroadleafTree_2015_MEAN` | numeric | Mean broadleaf tree top cover, 2015 | % | Macander and Nelson 2022 |
| `DeciduousShrub_2015_MEAN` | numeric | Mean deciduous shrub top cover, 2015 | % | Macander and Nelson 2022 |
| `EvergreenShrub_2015_MEAN` | numeric | Mean evergreen shrub top cover, 2015 | % | Macander and Nelson 2022 |
| `Forb_2015_MEAN` | numeric | Mean forb top cover, 2015 | % | Macander and Nelson 2022 |
| `Graminoid_2015_MEAN` | numeric | Mean graminoid top cover, 2015 | % | Macander and Nelson 2022 |
| `tmLichenLight_2015_MEAN` | numeric | Mean light macrolichen top cover, 2015 | % | Macander and Nelson 2022 |

All covariates are summarized within the valley bottom unless noted. NetMap attributes are from Falke and Paul (2024); attribute definitions are in the metadata of that data release.

### tributary_valley_bottoms.csv

One row per valley-bottom piece within a tributary sub-basin (HUC12) and fire event, from a spatial join of the `valley_bottoms_cdm2` polygons with HUC12 sub-basins, AICC fire perimeters, MTBS burn severity, and pond counts. A valley bottom stored as several pieces, or crossed by several fires, has several rows; script 02 combines them (piece areas and pond counts summed; fire attributes counted once).

| Column | Type | Description | Units / codes |
|---|---|---|---|
| `HUC12` | text | 12-digit hydrologic unit code of the tributary sub-basin (USGS 2020) | NA = outside the study sub-basins |
| `uRCA` | integer | Valley bottom ID (layer `valley_bottoms_cdm2`) | |
| `RCA_Area_SqKm` | numeric | Valley-bottom piece area | km² |
| `Point_Count` | integer | Number of mapped beaver ponds in the piece (all confidence classes) | ponds |
| `Fire_Event_Ignition_Date` | integer | Ignition date of the MTBS fire event in the valley bottom | YYYYMMDD; NA = no fire |
| `BS2_AreaKm2` | numeric | Area of low severity burn (MTBS class 2) | km²; NA = no MTBS data |
| `BS3_AreaKm2` | numeric | Area of moderate severity burn (MTBS class 3) | km²; NA = no MTBS data |
| `BS4_AreaKm2` | numeric | Area of high severity burn (MTBS class 4) | km²; NA = no MTBS data |

### passage_habitat_by_huc12.csv

Output of the Arctic grayling passage simulation (paper Methods; Appendix S2), one row per tributary sub-basin and passage probability.

| Column | Type | Description | Units / codes |
|---|---|---|---|
| `HUC12` | text | 12-digit hydrologic unit code of the tributary sub-basin | |
| `basin` | text | River basin | `chat` = Chatanika; `chen` = Chena; `good` = Goodpaster; `salc` = Salcha; `shaw` = Shaw Creek |
| `POP_rate` | integer | Probability that a grayling passes each beaver dam | % (100, 80, 50, 20) |
| `total_length_m` | numeric | Potential fish habitat in the sub-basin (stream length meeting the grayling habitat thresholds) | m |
| `pass_length_m` | numeric | Available fish habitat: potential habitat reachable by grayling at this passage probability | m |

### grayling_observations.csv

One row per Arctic grayling observation in the Yukon and Kuskokwim River basins (n = 899), with gradient and mean annual flow from the NetMap stream reach containing the observation (Appendix S2). Observations are from the Alaska Department of Fish and Game Alaska Freshwater Fish Inventory, as compiled in Falke and Paul (2024).

| Column | Type | Description | Units |
|---|---|---|---|
| `BASIN` | text | NetMap river region of the reach | |
| `HUC8` | text | 8-digit hydrologic unit code of the reach | |
| `GRADIENT_MEAN` | numeric | Mean reach gradient (NetMap) | proportion (m/m) |
| `MEANANNCMS_Brabets` | numeric | Mean annual flow, NetMap estimate labeled "Brabets" | m³/s |

## Data sources

Data created for this study: beaver pond points and polygons (mapped by W. Samuel, R. Allen, and E. Brashear) and the derived pond counts, pond areas, and fire timing by valley bottom.

External data used to derive the files above (full citations are in the paper's Literature Cited and Open Research Statement):

| Dataset | Used for | Citation |
|---|---|---|
| Alaska 0.5-m RGB/CIR satellite imagery composite, 2017 (Alaska Department of Natural Resources) | Pond mapping. The 2017 version is no longer available online; the imagery is not redistributed here. | AKDNR (2017). https://gis.data.alaska.gov/maps/SOA-DNR::ak-rgb-high-resolution-imagery-50cm/about |
| NetMap synthetic stream network, reach contributing areas, and stream attributes | Valley bottoms, geomorphology and hydrology covariates, stream edges for snapping, grayling habitat | Benda et al. (2007); Falke and Paul (2024). https://doi.org/10.5066/P95AV4JO |
| Alaska fire history perimeters (AICC) | Fire year, time since burn, percent burned | AICC (2022). https://fire.ak.blm.gov/ |
| Monitoring Trends in Burn Severity (MTBS), thematic burn severity | Burn severity classes | MTBS (2022). https://www.mtbs.gov/ |
| Plant functional type top cover, 2015 (30 m) | Vegetation covariates | Macander and Nelson (2022), ABoVE: Modeled Top Cover by Plant Functional Type over Alaska and Yukon, 1985–2020, ORNL DAAC. https://doi.org/10.3334/ORNLDAAC/2032; methods in Macander et al. (2022) |
| Continuous foliar cover of vegetation for North American Beringia, version 1.0 (10 m) | Percent woody cover | Nawrocki et al. (2021), Zenodo. https://doi.org/10.5281/zenodo.4770218 |
| National Hydrography Dataset, Watershed Boundary Dataset (HUC12, HUC8) | Tributary sub-basins | USGS (2020). https://www.usgs.gov/national-hydrography/national-hydrography-dataset |
| Arctic grayling observations (ADF&G Alaska Freshwater Fish Inventory), compiled with NetMap reach attributes | `grayling_observations.csv` | Falke and Paul (2024). https://doi.org/10.5066/P95AV4JO |
| Fish passage simulation code (J. Paul) | `passage_habitat_by_huc12.csv` | [citation and DOI pending] |
