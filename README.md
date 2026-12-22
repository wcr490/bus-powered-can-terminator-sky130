# Bus-Powered CAN Terminator (SKY130 130-nm CMOS)

Design and simulation-data release accompanying the manuscript:

> Chenrui Wu, *"A Bus-Powered CAN Terminator Exploiting Resistance Tolerance for Constant-Resistance Energy Harvesting and In-Frame Line Testing,"* submitted to *Microelectronics Journal* (Elsevier), 2026.

A standalone, bus-powered 130-nm CMOS Controller Area Network (CAN) terminator that exploits the ISO 11898-2 100–130 Ω resistance tolerance (a 2.31-mS conductance window) for constant-resistance energy harvesting and a 464-ns in-frame weak-line load test without an external power supply, clock, or inductor. All reported results are from simulation.

![Analog Layouts](figures/layout_overview.png)

## Post-Layout Summary (SKY130A 130-nm CMOS)

| Metric | Value | Condition |
| :--- | :--- | :--- |
| Port impedance $\operatorname{Re}\{Z(f)\}$ | 109.8–128.6 Ω (≥ 104.3 Ω loaded) | 1 kHz–20 MHz, 105 full-RC PVT/state points |
| Net stored power | 2.12 mW (2.17 mW gross, 48.5% branch eff.) | 2 V dominant, $V_S = 1.18$ V ($1.70\times$ net / $1.74\times$ gross vs. load-compatible passive) |
| Cold-start / continuous-silence hold | 79.0 ms / 3.54 ms | Empty 4.7 µF store, 1 Mbit/s, 3.8% min dominant share |
| Blind weak-line grading | 17 / 18 graded correctly (6 ungraded) | 24 random post-freeze weak lines across 3 transceivers, 2–25 m cables |
| Opposite-grade error | 0 / 400 (< 0.75% 95% upper bound) | 4 × 100 post-layout Monte Carlo at temperature extremes |
| Combined analog area | 0.215 mm² (4,117 + 211,300 µm²) | DRC/LVS-clean custom SKY130A layouts |

## Repository Structure

- `layouts/` — Final DRC/LVS-clean GDSII files (`can_terminator_harvester.gds`, `can_terminator_diagnostic.gds`).
- `netlists/` — Final schematic and full-RC extracted SPICE netlists for both analog blocks.
- `rtl/` — Digital controller and diagnostic backend SystemVerilog sources (`diagnostic_control.sv`, `terminal_backend.sv`).
- `data/` — Simulation summary records (JSON/CSV) backing the manuscript figures and tables.
- `figures/` — High-resolution analog layout overview (`layout_overview.png`).

## External Models & Toolchain (Not Bundled)

To respect third-party licenses, proprietary vendor models and PDK libraries are **not** included in this repository. Download them directly from their official sources to re-run transistor-level or transceiver-coupled simulations (see `THIRD_PARTY_NOTICES.md` for details):

- **SkyWater 130-nm PDK (`sky130A`)**: via [google/skywater-pdk](https://github.com/google/skywater-pdk) and [RTimothyEdwards/open_pdks](https://github.com/RTimothyEdwards/open_pdks) (Apache-2.0).
- **CAN Transceiver IBIS Models** (e.g., Texas Instruments TCAN1044 / TCAN1042 series): official product pages at [ti.com](https://www.ti.com/).
- **Off-Chip Schottky Diode Model** (Infineon BAT15): official product page at [infineon.com](https://www.infineon.com/).
- **Open-Source EDA Tools**: `ngspice`, `Magic`, `KLayout`, and `Netgen` (e.g., via `IIC-OSIC-TOOLS`).

## Licensing

- **Hardware designs, layouts, netlists, and RTL (`layouts/`, `netlists/`, `rtl/`)**: Licensed under the **Apache License 2.0** (see `LICENSE`).
- **Simulation datasets and figures (`data/`, `figures/`)**: Licensed under **Creative Commons Attribution 4.0 International (CC BY 4.0)** (see `LICENSE-DATA`).

## Citation

If you use these layouts, netlists, or simulation records, please cite the accompanying manuscript and the archived Zenodo dataset DOI (to be updated upon release).
