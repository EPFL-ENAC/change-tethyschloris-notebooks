using MAT: matread
using Dates: DateTime
using YAML: write_file
using NCDatasets: NCDataset, defGroup, defDim, defVar

"""
  prepare_parameters(; Psan::Float64 = 0.254, Pcla::Float64 = 0.244)

  Prepares a dictionary containing the parameters for the Tethys-Chloris model. The
  parameters are organized into different categories such as cell properties, debris cover
  parameters, simulation settings, landcover properties, rock properties, snow and ice
  properties, soil properties, urban properties, vegetation properties, vegetation dynamics,
  vegetation management, and exudation.

  The function takes optional keyword arguments for the soil properties (Psan and Pcla) and
  returns a dictionary with all the parameters.

  # Arguments
  - `Psan::Float64`: The percentage of sand in the soil. Default is 0.254.
  - `Pcla::Float64`: The percentage of clay in the soil. Default is 0.244.

  # Returns
  - `data::Dict{String,Any}`: A dictionary containing all the parameters for the
    Tethys-Chloris model, organized into different categories.
"""
function prepare_parameters(;
  Psan::AbstractFloat = 0.254,
  Pcla::AbstractFloat = 0.244,
)

  FT = Float64

  # ---------------------------------------------------------------------------
  # How to read the parameter dictionaries
  # ---------------------------------------------------------------------------
  # Depths are expressed in millimetres unless stated otherwise. Fractions are
  # dimensionless and normally range from 0 to 1. High and low refer to the
  # overstory and understory vegetation layers. Arrays contain one value per
  # crown area; NaN indicates that a parameter is unavailable or not used for
  # the selected configuration. Several secondary soil and optical properties
  # are derived by TethysChloris from the primary values supplied below.

  # Soil-layer interface depths [mm]. The differences between adjacent values
  # define the thicknesses of the 13 soil layers.
  # CH-Cha uses one crown area. High- and low-vegetation parameter arrays
  # therefore contain one element; ZR95 = 0 indicates an absent vegetation layer.
  Zs = FT.([0, 10, 20, 50, 100, 150, 200, 300, 400, 500, 600, 800, 1000, 1300])

  n_layers = length(Zs) - 1

  data = Dict{String,Any}()

  data["n_layers"] = n_layers

  # Cell and topographic properties
  # cellsize : nominal grid-cell size used in the area/contour-length terms
  # SvF      : sky-view factor [-]
  # SN       : stream identifier
  # Slo_top  : surface slope, dy/dx [-]
  # Ared     : fraction of the cell not occupied by rock [-]
  # aR       : vertical-to-horizontal hydraulic-conductivity anisotropy [-]
  # Parameters - Cell properties
  data["cell"] = Dict{String,Any}(
      "cellsize" => 1.0,
      "SvF" => 1.0,
      "SN" => 1.0,
      "Slo_top" => 0.0,
      "Ared" => 1.0,
      "aR" => 1.0,
  );

  # Debris-cover properties (mainly relevant over glaciers or snow)
  # alb      : debris albedo [-]
  # e_sur    : debris surface emissivity [-]
  # lan      : debris thermal conductivity [W m^-1 K^-1]
  # rho      : debris density [kg m^-3]
  # cs       : debris specific heat capacity [J kg^-1 K^-1]
  # dbThick  : debris-layer thickness [m]; zero disables the debris layer
  # zom      : debris aerodynamic roughness length [m]
  # Parameters - Debris cover parameters
  data["debris"] = Dict{String,Any}(
      "alb" => 0.13,
      "e_sur" => 0.94,
      "lan" => 0.945,
      "rho" => 1496.0,
      "cs" => 948.0,
      "dbThick" => 0.0,
      "zom" => 0.016,
  );

  # Simulation and spatial settings
  # Zs       : soil-layer interface depths [mm]
  # dt       : hydrologic model time step [s]
  # dtd      : vegetation-dynamics time step [day]
  # Lon/Lat  : site longitude and latitude [degrees]
  # DeltaGMT : local time offset from GMT [h]
  # t_bef/aft: time-window offsets used by the forcing/solar calculations
  # Zdes     : effective depth over which direct soil evaporation is distributed [mm]
  # Zinf     : effective depth over which infiltration enters the soil [mm]
  # Zbio     : biologically active soil depth [mm]
  # SPAR     : soil hydraulic formulation (1 = van Genuchten, 2 = Saxton-Rawls)
  # fpr      : precipitation-frequency/disaggregation factor [-]
  # CASE_ROOT: root-profile formulation selector
  # zatm     : meteorological measurement/reference height [m]
  # timerange: first and last timestamp represented by the forcing record
  data["simulation"] = Dict{String,Any}(
      "Zs" => Zs,
      "dt" => 3600,
      "dtd" => 1,
      "Lon" => 8.4104,
      "Lat" => 47.2102,
      "DeltaGMT" => 1,
      "t_bef" => 0.0,
      "t_aft" => 1.0,
      "Zdes" => 10.0,
      "Zinf" => 10.0,
      "Zbio" => 250.0,
      "SPAR" => 2,
      "fpr" => 1.0,
      "CASE_ROOT" => 1,
      "zatm" => 2.41,
      # "timerange" => [minimum(Datam), maximum(Datam)],
      "timerange" => [DateTime("2005-01-01T00:30:00"), DateTime("2014-12-31T23:30:00")],
  );

  # Land-cover fractions [-]. Cbare, Cwat, Curb, Crock, and the sum of Ccrown
  # must add to one. Ccrown contains one fraction for each vegetation crown area.
  # Cbare: bare soil; Cwat: open water; Curb: impervious/urban surface;
  # Crock: exposed rock; Ccrown: vegetated crown fractions.
  data["landcover"] = Dict{String,Any}(
      "Cbare" => 0.0,
      "Cwat" => 0.0,
      "Curb" => 0.0,
      "Crock" => 0.0,
      "Ccrown" => [1.0],
  );

  # Rock/bedrock properties
  # Kbot       : hydraulic conductivity at the soil-bedrock interface [mm h^-1]
  # Krock      : fractured-rock hydraulic conductivity [mm h^-1]
  # In_max_rock: maximum water interception storage on exposed rock [mm]
  data["rock"] = Dict{String,Any}("Kbot" => NaN64, "Krock" => NaN64, "In_max_rock" => 0.1);

  # Snow and ice parameters
  # TminS/TmaxS: lower/upper air-temperature thresholds for precipitation phase [degC]
  # WatFreez_Th: threshold for freezing open water [degC]
  # dz_ice     : ice/freezing-layer growth rate [mm h^-1]
  # Th_Pr_sno  : snowfall-intensity threshold used to identify new snow
  # ros_max1/2 : empirical maximum snow-density parameters [kg m^-3]
  # Ice_wc_sp  : maximum specific liquid-water content of ice [-]
  # ros_ice_thr: snow-density threshold for conversion to ice [kg m^-3]
  # Aice       : ice albedo [-]
  # dir/dif_vis/nir: initial direct/diffuse visible and near-infrared albedos [-]
  # Sp_SN_In   : snow interception capacity per unit leaf area [mm LAI^-1]
  data["snowice"] = Dict{String,Any}(
      "TminS" => -0.8,
      "TmaxS" => 2.8,
      "WatFreez_Th" => -8.0,
      "dz_ice" => 0.45,
      "Th_Pr_sno" => 8.0,
      "ros_max1" => 550.0,
      "ros_max2" => 300.0,
      "Ice_wc_sp" => 0.01,
      "ros_ice_thr" => 500.0,
      "Aice" => 0.28,
      "dir_vis" => 0.2,
      "dif_vis" => 0.2,
      "dir_nir" => 0.2,
      "dif_nir" => 0.2,
      "Sp_SN_In" => 5.9,
  );

  # Primary soil-texture parameters used to derive the hydraulic and thermal properties
  # Pcla       : clay mass fraction [-]
  # Psan       : sand mass fraction [-]
  # Porg       : soil organic-matter fraction [-]
  # Kfc        : hydraulic conductivity used to define field capacity [mm h^-1]
  # Phy        : matric-potential magnitude at the hygroscopic water content [kPa]
  # color_class: soil colour class used by the surface-radiation parameterization
  data["soil"] = Dict{String,Any}(
      "Pcla" => Pcla,
      "Psan" => Psan,
      "Porg" => 0.055,
      "Kfc" => 0.2,
      "Phy" => 10000.0,
      "color_class" => 0,
  );

  # Urban/impervious-surface properties
  # alb: albedo [-]; e_sur: emissivity [-]; BuildH: building height [m];
  # In_max_urb: maximum interception storage of the impervious surface [mm].
  data["urban"] =
      Dict{String,Any}("alb" => 0.15, "e_sur" => 0.92, "BuildH" => 12.0, "In_max_urb" => 5.0)

  # Vegetation parameters shared by the high and low vegetation layers
  # gcI  : canopy-interception evaporation parameter [mm^-1]
  # KcI  : canopy-interception drainage coefficient [mm]
  # Kct  : foliage-cover decay factor controlling throughfall [-]
  # Sllit: specific leaf area of litter [m2 litter kg^-1 dry matter]
  # Oa   : atmospheric/intercellular oxygen concentration [umol mol^-1]
  data["vegetation"] = Dict{String,Any}(
      "gcI" => 3.7,
      "KcI" => 0.06,
      "Kct" => 0.75,
      "Sllit" => 2.0,
      "Oa" => 210000.0,
  );

  # Height-dependent vegetation, photosynthesis, and plant-hydraulic parameters
  # ZRmax/ZR50 : maximum and 50%-cumulative rooting depths [mm]
  # Knit       : vertical canopy-nitrogen decay coefficient [-]
  # mSl        : change in specific leaf area with LAI
  # FI         : intrinsic quantum efficiency [umol CO2 umol^-1 photons]
  # Do         : vapour-pressure-deficit sensitivity of stomatal conductance [Pa]
  # a1         : coupling coefficient between assimilation and stomatal conductance
  # go         : minimum stomatal conductance [mol m^-2 s^-1]
  # CT         : photosynthesis pathway selector (3 = C3, 4 = C4)
  # DSE/Ha     : activation-energy and entropy terms for temperature response [kJ mol^-1]
  # gmes       : mesophyll conductance [mol CO2 m^-2 s^-1]
  # rjv        : Jmax-to-Vmax scaling factor [-]
  # Vmax       : maximum Rubisco capacity at 25 degC [umol CO2 m^-2 s^-1]
  # Psi_sto_00/50: water potentials at onset and 50% stomatal closure [MPa]
  # PsiL00/50  : leaf water potentials at 2% and 50% conductivity loss [MPa]
  # PsiX50     : xylem water potential at 50% conductivity loss [MPa]
  # Kleaf_max  : maximum leaf hydraulic conductivity
  # Cl/Cx      : leaf and stem hydraulic capacitances
  # Axyl       : xylem cross-sectional area per unit plant-functional-type area
  # Kx_max     : maximum xylem hydraulic conductivity
  # Sl         : specific leaf area [m2 leaf gC^-1]
  # Osm_reg_Max: maximum osmotic-regulation potential
  # eps_root_base: root filtration efficiency (used for mangrove applications)
  # d_leaf     : characteristic leaf dimension [cm]
  # Sp_LAI_In  : rainfall interception capacity per unit LAI [mm LAI^-1]
  # OM         : canopy clumping factor [-]
  # PFT_Class  : plant-functional-type class used to obtain optical properties
  data["vegetation"]["high"] = Dict{String,Any}(
      "ZRmax" => [NaN64],
      "ZR50" => [NaN64],
      "Knit" => [0.2],
      "mSl" => [0.0],
      "FI" => [0.081],
      "Do" => [1000.0],
      "a1" => [7.0],
      "go" => [0.01],
      "CT" => [3],
      "DSE" => [0.649],
      "Ha" => [72.0],
      "gmes" => [Inf64],
      "rjv" => [1.97],
      "Vmax" => [0.0],
      "Psi_sto_00" => [-0.5],
      "Psi_sto_50" => [-2.0],
      "PsiL00" => [-2.7],
      "PsiL50" => [-5.6],
      "PsiX50" => [-3.5],
      "Kleaf_max" => [5.0],
      "Cl" => [1200.0],
      "Axyl" => [15.0],
      "Kx_max" => [80000.0],
      "Cx" => [150.0],
      "Sl" => [0.016],
      "Osm_reg_Max" => [0.0],
      "eps_root_base" => [0.9],
      "d_leaf" => [3.5],
      "Sp_LAI_In" => [0.2],
      "OM" => [1.0],
      "PFT_Class" => [0],
  );

  data["vegetation"]["low"] = Dict{String,Any}(
      "ZRmax" => [NaN64],
      "ZR50" => [NaN64],
      "Knit" => [0.15],
      "mSl" => [0.0],
      "FI" => [0.081],
      "Do" => [1000.0],
      "a1" => [6.0],
      "go" => [0.01],
      "CT" => [3],
      "DSE" => [0.656],
      "Ha" => [55.0],
      "gmes" => [Inf64],
      "rjv" => [2.4],
      "Vmax" => [96.0],
      "Psi_sto_00" => [-0.5],
      "Psi_sto_50" => [-3.0],
      "PsiL00" => [-0.9],
      "PsiL50" => [-4.0],
      "PsiX50" => [-4.5],
      "Kleaf_max" => [5.0],
      "Cl" => [1200.0],
      "Axyl" => [0.0],
      "Kx_max" => [80000.0],
      "Cx" => [150.0],
      "Sl" => [0.035],
      "Osm_reg_Max" => [0.0],
      "eps_root_base" => [0.9],
      "d_leaf" => [0.8],
      "Sp_LAI_In" => [0.2],
      "OM" => [1.0],
      "PFT_Class" => [13],
  );

  # Vegetation-dynamics and phenology parameters (one dictionary per crown area)
  # Sl/mSl   : specific leaf area and its LAI-dependent slope
  # r        : maintenance-respiration rate at 10 degC [gC gN^-1 day^-1]
  # gR       : fraction of assimilated carbon used by growth respiration [-]
  # LtR      : maximum leaf-to-root allocation ratio [-]
  # eps_ac   : allocation-to-carbohydrate-reserve parameter [-]
  # aSE      : plant type (0 evergreen, 1 seasonal, 2 grass, 3 crop)
  # Trr      : reserve translocation rate [gC m^-2 day^-1]
  # dd_max   : maximum drought-driven mortality rate [day^-1]
  # dc_C     : cold-driven mortality coefficient
  # Tcold    : cold leaf-shedding threshold [degC]
  # drn/dsn  : fine-root and sapwood turnover rates [day^-1]
  # age_cr   : critical leaf age [day]
  # Bfac_lo/ls: water-stress thresholds for leaf onset/shedding [-]
  # Tlo/Tls  : mean-temperature thresholds for leaf onset/shedding [degC]
  # mjDay    : latest Julian day allowed for leaf onset
  # LDay_min : minimum day length for leaf onset [h]
  # dmg      : day of maximum growth
  # Mf/Wm    : fruit-maturation and wood-turnover rates [day^-1]
  # LAI_min  : minimum retained leaf area index [-]
  # LDay_cr  : day-length threshold for senescence [h]
  # PsiG50/99: water potentials at 50% and 99% growth reduction [MPa]
  # gcoef    : maximum growth-rate coefficient [gC m^-2 day^-1]
  # Klf      : turnover/fall rate of dead leaves [day^-1]
  # fab/fbe  : above- and below-ground sapwood/reserve fractions [-]
  # ff_r     : reference allocation fraction to fruits/reproduction [-]
  # PAR_th   : photosynthetically active radiation threshold
  # PsiL00/50: leaf-hydraulic vulnerability thresholds [MPa]
  # Nl       : leaf carbon-to-nitrogen ratio [gC gN^-1]
  data["vegetationdynamics"] = Dict{String,Any}(
      "high" => [
          Dict{String,Any}(
              "Sl" => 0.016,
              "mSl" => 0.0,
              "r" => 0.030,
              "gR" => 0.25,
              "LtR" => 1.0,
              "eps_ac" => 1.0,
              "aSE" => 1,
              "Trr" => 3.5,
              "dd_max" => 1/365,
              "dc_C" => 2/365,
              "Tcold" => 7.0,
              "drn" => 1/1095,
              "dsn" => 1/365,
              "age_cr" => 150.0,
              "Bfac_lo" => 0.95,
              "Bfac_ls" => NaN64,
              "Tlo" => 12.9,
              "Tls" => NaN64,
              "mjDay" => 180,
              "LDay_min" => 11.0,
              "dmg" => 35.0,
              "Mf" => 1/50,
              "Wm" => 1/16425,
              "LAI_min" => 0.01,
              "LDay_cr" => 12.30,
              "PsiG50" => -0.45,
              "PsiG99" => -1.2,
              "gcoef" => 3.5,
              "Klf" => 1/15,
              "fab" => 0.74,
              "fbe" => 0.26,
              "ff_r" => 0.1,
              "PAR_th" => NaN64,
              "PsiL50" => -5.6,
              "PsiL00" => -2.7,
              "Nl" => 30.0,
          ),
      ],
      "low" => [
          Dict{String,Any}(
              "Sl" => 0.035,
              "mSl" => 0.0,
              "r" => 0.06,
              "gR" => 0.25,
              "LtR" => 0.35,
              "eps_ac" => 0.2,
              "aSE" => 2,
              "Trr" => 2.0,
              "dd_max" => 1/45,
              "dc_C" => 7/365,
              "Tcold" => -2.0,
              "drn" => 1/450,
              "dsn" => 1/365,
              "age_cr" => 180.0,
              "Bfac_lo" => 0.99,
              "Bfac_ls" => -7.0,
              "Tlo" => 0.0,
              "Tls" => NaN64,
              "mjDay" => 250,
              "LDay_min" => 10.7,
              "dmg" => 20.0,
              "Mf" => 1/50,
              "Wm" => 0.0,
              "LAI_min" => 0.1,
              "LDay_cr" => 10.7,
              "PsiG50" => -3.0,
              "PsiG99" => -4.0,
              "gcoef" => 3.5,
              "fab" => 0.0,
              "fbe" => 1.0,
              "Klf" => 1/50,
              "ff_r" => 0.1,
              "PAR_th" => NaN64,
              "PsiL50" => -4.0,
              "PsiL00" => -0.9,
              "Nl" => 23.0,
          ),
      ],
  );

  # Vegetation-management parameters (one dictionary per crown area)
  # jDay_cut      : Julian days of cutting or grazing
  # LAI_cut       : LAI remaining after cutting/grazing
  # B_harv        : harvested biomass; -1 denotes complete harvest [gC m^-2]
  # fract_log     : fraction of above-ground biomass removed by logging
  # fire_eff      : fire-effect coefficient
  # funb_nit      : fraction of nitrogen left unburned
  # fract_girdling: fraction of vegetation affected by girdling
  # Crop_B        : initial crop biomass pools [gC m^-2]
  # Crop_crown    : crop crown-cover parameter
  # fract_resprout: below-ground fraction surviving and able to resprout
  # fract_left    : fraction of leaves/dead leaves left after disturbance
  # fract_left_fr : fraction of fruits left after disturbance
  # fract_left_AB/BG: fractions of above-/below-ground woody biomass left
  data["vegetationmanagement"] = Dict{String,Any}(
      "high" => [
          Dict{String,Any}(
              "LAI_cut" => 0.0,
              "B_harv" => 0.0,
              "fract_log" => 0.0,
              "fire_eff" => 0.0,
              "funb_nit" => 0.15,
              "fract_girdling" => 0.0,
              "Crop_B" => [0.0, 0.0],
              "Crop_crown" => 1.0,
              "fract_resprout" => 0.2,
              "fract_left" => 1.0,
              "fract_left_fr" => 0.0,
              "fract_left_AB" => 0.0,
              "fract_left_BG" => 1.0,
          ),
      ],
  );
  data["vegetationmanagement"]["low"] = [Dict{String,Any}()];
  data["vegetationmanagement"]["low"][1] = copy(data["vegetationmanagement"]["high"][1]);
  data["vegetationmanagement"]["low"][1]["jDay_cut"] = [125, 156, 186, 217, 247, 278];
  data["vegetationmanagement"]["low"][1]["LAI_cut"] = 1.68;

  # Root-exudation setting. bfix controls whether biological nitrogen fixation
  # is enabled for each high- and low-vegetation crown area.
  data["exudation"] = Dict{String,Any}(
      "high" => [Dict{String,Any}("bfix" => false)],
      "low" => [Dict{String,Any}("bfix" => false)],
  );

  return data
end

"""
  save_parameters(data::AbstractDict, filepath::AbstractString)

  Saves the given parameters data to a YAML file at the specified filepath.

  # Arguments
  - `data::AbstractDict`: A dictionary containing the parameters to be saved.
  - `filepath::AbstractString`: The path where the YAML file will be saved.
"""
function save_parameters(data::AbstractDict, filepath::AbstractString)
  write_file(filepath, data)

  return nothing
end

"""
  prepare_netcdf(input_data_path, ca_data_path, filepath; ZR95_L = [250.0], Pre_frac = 1.0)

  Prepares a NetCDF file with the necessary structure and variables for the Tethys-Chloris model.
  It reads the input meteorological data and atmospheric CO2 concentration data from the specified paths,
  processes them, and saves them in a NetCDF format at the given filepath.

  # Arguments
  - `input_data_path::AbstractString`: Path to the input meteorological data in .mat format.
  - `ca_data_path::AbstractString`: Path to the atmospheric CO2 concentration data in .mat format.
  - `filepath::AbstractString`: Path where the prepared NetCDF file will be saved.
  - `ZR95_L::Vector{Float64}`: Optional vector specifying the ZR95 parameter for low vegetation. Default is [250.0].
  - `Pre_frac::Float64`: Optional scaling factor for the precipitation data. Default is 1.0.

"""
function prepare_netcdf(
  input_data_path::AbstractString,
  ca_data_path::AbstractString,
  filepath::AbstractString;
  ZR95_L::AbstractVector = [250.0],
  Pre_frac::Number = 1.0,
)
  FT = Float64

  input_data = matread(input_data_path)

  start_time = 1
  end_time = 87648

  input_data = process_data(input_data, start_time, end_time)
  Datam = datevec(input_data["Date"])

  ca_data = matread(ca_data_path)
  ca_data["Date_CO2"] = vec(ca_data["Date_CO2"])

  Zs = FT.([0, 10, 20, 50, 100, 150, 200, 300, 400, 500, 600, 800, 1000, 1300])

  n_layers = length(Zs) - 1

  isfile(filepath) && rm(filepath)

# -----------------------------------------------------------------------------
# NetCDF layout and variable guide
# -----------------------------------------------------------------------------
# Dimensions
# hours              : hourly forcing time steps
# crownareas          : vegetation crown areas represented at the site
# carbonpools         : 1 leaves, 2 sapwood, 3 fine roots, 4 live stemwood,
#                       5 fruits/flowers, 6 dead stemwood, 7 dead leaves,
#                       8 dead fruits
# nutrient            : nitrogen (N), phosphorus (P), and potassium (K)
# layers              : soil-layer interfaces; layerbelowsurface: soil layers
# biogeochemistrypools: pools required by the optional biogeochemistry module
#
# Meteorological forcing variables
# Zs   : soil-layer interface depths [mm]
# Pr   : precipitation [mm h^-1]
# Ta   : air temperature at the reference height [degC]
# Ws   : wind speed at the reference height [m s^-1]
# ea   : actual vapour pressure [kPa]
# SAD1/SAD2: diffuse incoming UV-visible / near-infrared radiation [W m^-2]
# SAB1/SAB2: direct incoming UV-visible / near-infrared radiation [W m^-2]
# Pre  : atmospheric pressure [hPa]
# N    : cloud fraction [0-1], or measured incoming longwave radiation [W m^-2]
#        when values exceed 1; TethysChloris detects the representation used
# Tdew : dew-point temperature [degC]
# esat : saturation vapour pressure [kPa]
# PARB/PARD: direct and diffuse photosynthetically active radiation [W m^-2]
# Ds   : non-negative vapour-pressure deficit, esat - ea [kPa]
# Ca   : atmospheric CO2 concentration [umol mol^-1]
#
# Hydrologic initial conditions
# Ci_sun/Ci_shd: internal CO2 of sunlit/shaded leaves [umol mol^-1]
# In       : canopy interception storage [mm]
# O        : liquid volumetric soil water content for each layer [-]
# SWE/SND  : snow water equivalent [mm] and snow depth [m]
# Ts/Tdamp : surface and soil damping-depth temperatures [degC]
# Tdp      : initial soil-temperature profile [degC]
# In_urb/In_rock/In_Litter/In_SWE: initial interception stores [mm]
# SP_wc    : snowpack liquid-water content [-]
# ros      : snow density [kg m^-3]
# t_sls    : time since the last snowfall [h]
# e_sno/tau_sno: snow emissivity and optical depth [-]
# EK       : rainfall kinetic-energy state [J m^-2 h^-1]
# WAT/ICE  : open-water and ice water-equivalent stores [mm]
# IP_wc    : impermeable-surface water content [-]
# ICE_D    : ice depth [m]
# FROCK    : initial rock-cover state/fraction [-]
# Ws_under : wind speed beneath the canopy [m s^-1]
#
# Vegetation initial conditions (defined separately for high and low layers)
# Rrootl : fine-root length index
# LAI/SAI: leaf and stem area indices [m2 m^-2]
# PHE_S  : phenological state (1 dormant, 2 maximum growth,
#          3 normal growth, 4 senescence)
# dflo   : days since leaf onset [day]
# AgeL   : mean leaf age [day]
# e_rel  : relative photosynthetic efficiency associated with leaf age [-]
# hc     : canopy height [m]
# Nreserve/Preserve/Kreserve: plant nutrient reserves [g nutrient m^-2]
# FNC    : nitrogen-stress factor [-]
# Vx/Vl  : xylem and leaf water stores [mm per m2 PFT]
# TBio   : standing vegetation biomass [ton dry matter ha^-1]
# TdpI   : running soil-temperature state used by vegetation dynamics [degC]
# ZR95   : depth containing 95% of the root system [mm]
# B      : eight initial vegetation carbon pools [gC m^-2]
# NupI   : initial integrated uptake of N, P, and K
# BLit   : litter biomass [kg dry matter m^-2]
# RexmyI : integrated root-exudation / mycorrhizal carbon terms [gC m^-2 day^-1]
  NCDataset(filepath, "c") do ds

    hours = 1:length(Datam)
    defDim(ds, "hours", length(hours))
    defVar(ds, "hours", hours, ("hours",))
    defVar(ds, "datetime", Datam, ("hours",))

    defDim(ds, "crownareas", 1)
    defVar(ds, "crownareas", [1], ("crownareas",))

    defDim(ds, "carbonpools", 8)
    defVar(ds, "carbonpools", 1:8, ("carbonpools",))

    defDim(ds, "nutrient", 3)
    nutr = defVar(ds, "nutrient", ["N", "P", "K"], ("nutrient",))

    defDim(ds, "layers", length(Zs))
    defDim(ds, "layerbelowsurface", n_layers)

    defDim(ds, "biogeochemistrypools", 55)

    ### Forcing inputs
    defVar(ds, "Zs", Zs, ("layers",))

    # ForcingInputs - Meteorological inputs
    defVar(ds, "Pr", input_data["Pr"][hours] * Pre_frac, ("hours",))
    defVar(ds, "Ta", input_data["Ta"][hours], ("hours",))
    defVar(ds, "Ws", input_data["Ws"][hours], ("hours",))
    defVar(ds, "ea", input_data["ea"][hours], ("hours",))
    defVar(ds, "SAD1", input_data["SAD1"][hours], ("hours",))
    defVar(ds, "SAD2", input_data["SAD2"][hours], ("hours",))
    defVar(ds, "SAB1", input_data["SAB1"][hours], ("hours",))
    defVar(ds, "Pre", input_data["Pre"][hours], ("hours",))
    defVar(ds, "SAB2", input_data["SAB2"][hours], ("hours",))
    defVar(ds, "N", input_data["Latm"][hours], ("hours",)) # TODO: explain why this is happening
    defVar(ds, "Tdew", input_data["Tdew"][hours], ("hours",))
    defVar(ds, "esat", input_data["esat"][hours], ("hours",))
    defVar(ds, "PARB", input_data["PARB"][hours], ("hours",))
    defVar(ds, "PARD", input_data["PARD"][hours], ("hours",))

    Ds = max.(input_data["esat"][hours] - input_data["ea"][hours], 0)
    defVar(ds, "Ds", Ds, ("hours",))

    date_index = finddate(ca_data, input_data["Date"], start_time)
    Ca = vec(ca_data["Ca"][date_index:finddate(ca_data, input_data["Date"], end_time)])
    defVar(ds, "Ca", Ca, ("hours",))

    # ForcingInputs - Anthropogenic inpus
    # Both inputs are optional and should be created if missing

    ### Initial conditions

    state = defGroup(ds, "state")

    # Hydrologic state variables
    hsv = defGroup(state, "hydrologic")

    defVar(hsv, "SWE", 0.0, ())
    defVar(hsv, "SND", 0.0, ())
    defVar(hsv, "Ts", input_data["Ta"][1] + 2.0, ())
    defVar(hsv, "Tdamp", 15.0, ())
    defVar(hsv, "In_urb", 0.0, ())
    defVar(hsv, "In_rock", 0.0, ())
    defVar(hsv, "SP_wc", 0.0, ())
    defVar(hsv, "In_Litter", 0.0, ())
    defVar(hsv, "In_SWE", 0.0, ())
    defVar(hsv, "ros", 0.0, ())
    defVar(hsv, "t_sls", 0.0, ())
    defVar(hsv, "e_sno", 0.97, ())
    defVar(hsv, "tau_sno", 0.0, ())
    defVar(hsv, "EK", 0.0, ())
    defVar(hsv, "WAT", 0.0, ())
    defVar(hsv, "ICE", 0.0, ())
    defVar(hsv, "IP_wc", 0.0, ())
    defVar(hsv, "ICE_D", 0.0, ())
    defVar(hsv, "FROCK", 0.0, ())
    defVar(hsv, "Ws_under", 1.0, ())

    Tdp = 15 * ones(FT, n_layers)
    defVar(hsv, "Tdp", Tdp, ("layerbelowsurface",))

    ## Height-dependent state variables - high vegetation
    hsv_H = defGroup(hsv, "high")
    defVar(hsv_H, "Ci_sun", [Ca[1]], ("crownareas",))
    defVar(hsv_H, "Ci_shd", [Ca[1]], ("crownareas",))
    defVar(hsv_H, "In", [0.0], ("crownareas",))
    defVar(hsv_H, "Vx", [0.0], ("crownareas",))
    defVar(hsv_H, "Vl", [0.0], ("crownareas",))

    ## Height-dependent state variables - low vegetation
    hsv_L = defGroup(hsv, "low")
    defVar(hsv_L, "Ci_sun", [Ca[1]], ("crownareas",))
    defVar(hsv_L, "Ci_shd", [Ca[1]], ("crownareas",))
    defVar(hsv_L, "In", [0.0], ("crownareas",))
    defVar(hsv_L, "Vx", [0.0], ("crownareas",))
    defVar(hsv_L, "Vl", [100.0], ("crownareas",))

    # Auxiliary variables
    auxiliary = defGroup(ds, "auxiliary")
    vav = defGroup(auxiliary, "vegetation")

    # Height-dependent auxiliary variables - high vegetation
    vav_H = defGroup(vav, "high")
    defVar(vav_H, "Rrootl", [0.0], ("crownareas",))
    defVar(vav_H, "TBio", [0.0], ("crownareas",))
    defVar(vav_H, "hc", [0.0], ("crownareas",))

    vsv = defGroup(state, "vegetation")

    # Height-dependent state variables - high vegetation
    vsv_H = defGroup(vsv, "high")
    defVar(vsv_H, "LAI", [0.0], ("crownareas",))
    defVar(vsv_H, "PHE_S", [0], ("crownareas",))
    defVar(vsv_H, "dflo", [0.0], ("crownareas",))
    defVar(vsv_H, "AgeL", [0.0], ("crownareas",))
    defVar(vsv_H, "e_rel", [0.0], ("crownareas",))
    defVar(vsv_H, "SAI", [0.0], ("crownareas",))
    defVar(vsv_H, "Nreserve", [0.0], ("crownareas",))
    defVar(vsv_H, "Preserve", [0.0], ("crownareas",))
    defVar(vsv_H, "Kreserve", [0.0], ("crownareas",))
    defVar(vsv_H, "FNC", [1.0], ("crownareas",))
    defVar(vsv_H, "TdpI", [2.0], ("crownareas",))
    defVar(vsv_H, "B", zeros(FT, 8), ("carbonpools",))
    defVar(vsv_H, "NupI", zeros(FT, 3), ("nutrient",))

    # Height-dependent auxiliary variables - low vegetation
    vav_L = defGroup(vav, "low")
    defVar(vav_L, "Rrootl", [4250.0], ("crownareas",))
    defVar(vav_L, "hc", [0.05], ("crownareas",))
    defVar(vav_L, "TBio", [1.0], ("crownareas",))

    # Height-dependent state variables - low vegetation
    vsv_L = defGroup(vsv, "low")
    defVar(vsv_L, "LAI", [0.96], ("crownareas",))
    defVar(vsv_L, "PHE_S", [3], ("crownareas",))
    defVar(vsv_L, "dflo", [0.0], ("crownareas",))
    defVar(vsv_L, "AgeL", [115.0], ("crownareas",))
    defVar(vsv_L, "e_rel", [1.0], ("crownareas",))
    defVar(vsv_L, "SAI", [0.001], ("crownareas",))
    defVar(vsv_L, "TdpI", [2.0], ("crownareas",))
    defVar(vsv_L, "ZR95", ZR95_L, ("crownareas",))
    defVar(
        vsv_L,
        "B",
        [29.0, 0.0, 445.0, 320.0, 0.0, 0.0, 29.0, 0.0],
        ("carbonpools",),
    )
    defVar(vsv_L, "NupI", zeros(FT, 3), ("nutrient",))
    defVar(vsv_L, "Nreserve", [1000.0], ("crownareas",))
    defVar(vsv_L, "Preserve", [1000.0], ("crownareas",))
    defVar(vsv_L, "Kreserve", [1000.0], ("crownareas",))
    defVar(vsv_L, "FNC", [1.0], ("crownareas",))

    # Biogeochemistry auxiliary variables
    bav = defGroup(auxiliary, "biogeochemistry")
    defVar(bav, "BLit", [0.0], ("crownareas",))

    # Biogeochemistry state variables
    bsv = defGroup(state, "biogeochemistry")
    defVar(bsv, "RexmyI", zeros(FT, 3), ("nutrient",))
  end

  return nothing
end
