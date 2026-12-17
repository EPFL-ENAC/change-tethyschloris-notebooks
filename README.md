# change-tethyschloris-notebooks

Course notebooks for the plot-scale [Tethys-Chloris (T&C) model](https://epfl-enac.github.io/change-tethyschloris-doc/stable/), designed to run in a [Renku](https://renkulab.io/) session.

## Running the exercises

1. Launch a session from the Renku project. The course image ships a preconfigured Julia environment — nothing to install locally.
2. Open the notebooks with the **Julia** kernel:
   - `exercise1/CH-Cha.ipynb` — CH-Chamau case study: model setup, soil-moisture dynamics, and sensitivity analysis
   - `exercise2/exercise2.ipynb` — CH-Laegern case study: vegetation dynamics, model validation, and climate scenarios
   - `exercise2d/exercise2d.ipynb` — 2D (spatial) extension, ships with its own data

Input files (`.mat` forcing and CO₂ data, validation observations) are baked into the image at `/opt/tc-data` and copied into each exercise's `data/` (and `Files_validation/`) folder when the session starts by `docker/tc-seed-data.sh`. Notebooks generate further inputs (YAML parameters, NetCDF forcing) into `data/` and stream simulation results into `results/`.

## Repository layout

- `exercise1/`, `exercise2/`, `exercise2d/` — the course notebooks and their preparation scripts
- `utils/data_utils.jl` — shared data-handling helpers
- `docker/` — course image: precompiled Julia environment (`/opt/tc-baked`) and baked input data (`/opt/tc-data`)

## Data provenance

The meteorological forcing is derived from observations of the [Swiss FluxNet](https://www.swissfluxnet.ethz.ch/) monitoring network (sites CH-Chamau and CH-Laegern). The Chamau 2005–2024 ICOS data are licensed [CC-BY-4](https://creativecommons.org/licenses/by/4.0/) (ICOS Carbon Portal, handle [11676/_BRGI6F0aH0BpH6M9QscIcym](https://hdl.handle.net/11676/_BRGI6F0aH0BpH6M9QscIcym)); attribution required when redistributing derived products.

## References

- Fatichi, S., Ivanov, V. Y., & Caporali, E. (2012). A mechanistic ecohydrological model to investigate complex interactions in cold and warm water-controlled environments: 1. Theoretical framework and plot-scale analysis. *Journal of Advances in Modeling Earth Systems, 4*(2).
- Fatichi, S., Zeeman, M. J., Fuhrer, J., & Burlando, P. (2014). Ecohydrological effects of management on subalpine grasslands: From local to catchment scale. *Water Resources Research, 50*(1), 148–164.
- [Laboratory of Catchment Hydrology and Geomorphology (CHANGE)](https://www.epfl.ch/labs/change/)
- [T&C source code (Julia)](https://github.com/CHANGE-EPFL/TethysChloris.jl) · [T&C source code (MATLAB)](https://github.com/simonefatichi/TeC_Source_Code)
