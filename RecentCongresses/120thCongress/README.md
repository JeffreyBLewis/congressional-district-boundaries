# 120th Congress (elected November 2026)

Nine states used new congressional district plans in the 2026 elections.
Their `GeoJson/<State>_120_to_120.geojson` files are built by
`make_120th_districts.R` from the boundary files in `sources/`, each of which
was retrieved from a state government source on 2026-12-29:

| State | Plan | File in `sources/` | Retrieved from |
|---|---|---|---|
| Alabama | Act 2023-563 (the Legislature's 2023 plan, reinstated for 2026) | `AL_2023_CONG_LEGISLATIVE_PLAN.geojson` | Alabama Legislature Reapportionment Office, <https://alabamaredistrictingplans-algeohub.hub.arcgis.com> (feature service `2023_CONG_LEGISLATIVE_PLAN`) |
| California | AB 604 / Proposition 50 (2025) | `CA_AB604.zip` | California Senate Elections Committee, <https://selc.senate.ca.gov/node/1171> |
| Florida | HB 1-D (2026), plan EOGPCRP2026 | `FL_EOGPCRP2026.zip` | Florida Senate, <https://www.flsenate.gov/Session/Redistricting/Congressional> |
| Louisiana | Act 2 (SB 121), 2026 Regular Session | `LA_Act_2_2026_RS_Shapefile.zip` | Louisiana Legislature, <https://redist.legis.la.gov> |
| North Carolina | S.L. 2025-95 (SB 249) | `NC_SL_2025-95_Shapefile.zip` | North Carolina General Assembly, <https://www.ncleg.gov/Redistricting> |
| Ohio | Ohio Redistricting Commission plan adopted 2025-10-31 | `OH_Redistricting_Commission_2025-10-31_adopted_plan.zip` | Ohio Redistricting Commission, <https://redistricting.ohio.gov/maps> |
| Tennessee | Pub. Ch. 3 (HB 7003), 2nd Extraordinary Session, 2026 | `TN_TNMap_congressional_districts_2026.geojson` | State of Tennessee STS-GIS, <https://tnmap.tn.gov/arcgis/rest/services/ADMINISTRATIVE_BOUNDARIES/LEGISLATIVE_DISTRICTS/MapServer/2> |
| Texas | HB 4 (2025), PLANC2333 | `TX_PLANC2333.zip` | Texas Legislative Council, <https://data.capitol.texas.gov/dataset/planc2333> |
| Utah | Court-ordered plan (Nov. 10, 2025) | `UT_UGRC_us_congress_districts_2026_to_2032.geojson` | Utah Geospatial Resource Center, <https://gis.utah.gov/products/sgid/political/us-congressional-districts/> |

The three `.geojson` sources are ArcGIS REST query results
(`query?where=1=1&outFields=*&outSR=4269&f=geojson`).

Notes on processing:

* **Ohio.** The Commission published its plan as a block assignment file, not
  as shapes.  The script dissolves the Census Bureau's 2020 TIGER/Line blocks
  for Ohio by assigned district.
* **Shoreline.** The state files run offshore (and, for Ohio, across Lake
  Erie).  The 115th-119th Congress shapes in this collection stop at the
  shoreline of the Census cartographic boundary files (see
  `Patches/15-full_resolution_115_to_120`), so the
  coastal states (all but Tennessee and Utah) are clipped to the Census
  `cb_2024_us_state_500k` state outline.  Detached specks under one hectare
  left by the clip are dropped.  Run with `CLIP_TO_SHORELINE=FALSE` to keep
  the full extent of the state files.
* Coordinates are NAD83 (EPSG:4269) rounded to 6 decimal places.

Missouri and Virginia enacted new plans that were not used in November 2026
(Missouri's was suspended by referendum petition and then rejected by voters;
Virginia's enabling amendment was struck down), so both keep their earlier
districts.

All other states carried their districts over.
`extend_unchanged_states_to_120th.py` renamed their `*_to_119.geojson` files to
`*_to_120.geojson` and updated `endcong`, `id`, `note` and `lastchange`,
leaving the geometry as it was.

Every district, new or carried over, was compared with the Census Bureau's
TIGER/Line 2026 120th Congress files (`tl_2026_SS_cd120`).  Each of the 435
districts overlaps its Census counterpart with an intersection-over-union of
at least 0.99 (at least 0.9989 for the nine rebuilt states).
