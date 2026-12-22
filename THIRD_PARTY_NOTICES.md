# Third-Party Notices and External Model Sources

This repository contains only original circuit layouts, netlists, RTL, figures, and simulation summary records created by the author. **No third-party PDK model files, vendor IBIS/SPICE models, or external EDA binaries are redistributed here.**

To reproduce full circuit simulations, obtain the external dependencies directly from their upstream providers:

| Component | Usage in Study | Official Source & License |
| :--- | :--- | :--- |
| SkyWater 130-nm PDK (`sky130A`) | Transistor, resistor (`xhigh_po`), capacitor, and corner models for schematic and post-layout extraction | [google/skywater-pdk](https://github.com/google/skywater-pdk) / [open_pdks](https://github.com/RTimothyEdwards/open_pdks) — Apache-2.0 |
| Texas Instruments CAN Transceiver IBIS Models (e.g., TCAN1044) | System-level mixed-signal CAN bus traffic replay and weak-line benchmarks | [Texas Instruments](https://www.ti.com/) — Subject to TI IBIS model terms of use (not redistributed) |
| Infineon BAT15 Schottky Diode Model | Off-chip storage charging rectifier in transient simulations | [Infineon Technologies](https://www.infineon.com/) — Subject to Infineon simulation model terms (not redistributed) |
| `ngspice`, `Magic`, `KLayout`, `Netgen` | Circuit simulation, physical layout, DRC, RC extraction, and LVS verification | Respective upstream open-source licenses (BSD / MIT / GPL) |
