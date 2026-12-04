# ASUS PRIME X670E-PRO WIFI UEFI

A reference for the voltage settings and readings on the **Ai Tweaker** page and its **Advanced Memory Voltages** sub-menu (AM5, Ryzen 7000/9000 series, DDR5).

> **How to read this guide**
>
> - **Setting** = something you can change (dropdown or text field).
> - **Reading** = a live, read-only measurement.
> - "Default" means what Auto or JEDEC typically uses. Exact Auto values vary by CPU, BIOS version, and memory kit.
> - **HWiNFO64** = the sensor name to look for in HWiNFO64's Sensors window, and the group it sits under. See [Finding them in HWiNFO64](#finding-them-in-hwinfo64).
> - "Typical safe range" is a general guideline for daily use on air or AIO cooling, not a guarantee. Check your specific CPU and RAM kit specs before changing anything.

---

## Part 1: CPU Voltages (Ai Tweaker page)

![Ai Tweaker page: Actual VRM Core Voltage, Core VID, SOC and VDDIO / MC voltage](.github/images/bios/ai-3.webp)

### Actual VRM Core Voltage (setting + reading)

- **What it is:** The voltage the motherboard's VRM delivers to the CPU cores. The box on the left shows the live output; the dropdown sets the mode.
- **HWiNFO64:** `Vcore` in the **ASUS PRIME X670E-PRO WIFI (Nuvoton NCT6799D)** group (likely match; both come from the board, not the CPU). Your screenshot shows 1.224 V under load.
- **Modes:** Auto, Manual (fixed), Offset (adds or subtracts from what the CPU requests).
- **Default:** Auto. The value moves constantly with load (roughly 0.3 V at idle up to about 1.3 V under heavy load).
- **Typical range under load:** about 0.9 to 1.35 V.
- **Notes:** Manual mode locks the voltage and is usually worse for efficiency on Ryzen. Offset (negative) is the common way to undervolt.

### Core VID (setting)

- **What it is:** The voltage the CPU _requests_ from the VRM at its current frequency and load.
- **HWiNFO64:** `Core VIDs` in the **CPU [#0]: AMD Ryzen 5 7600X** group. Expand it for the per-core values.
- **Default:** Auto.
- **Typical range:** about 0.4 to 1.5 V. Single-core boosts can briefly request high values.
- **Notes:** It is a request, not a measurement. The real voltage differs because of load-line droop. The BIOS help text says a custom value sets the core VID while idle-core power saving (such as CC6 sleep) stays active.

### Core Local Voltage Reading (reading)

- **What it is:** The true core voltage as sensed by the processor itself.
- **HWiNFO64:** `CPU VDDCR_VDD Voltage (SVI3 TFN)` in the **CPU [#0]: AMD Ryzen 5 7600X: Enhanced** group (likely match; the CPU-side reading). Your screenshot shows 1.192 V under load.
- **Notes:** The most accurate core voltage number on the page. It is normally a few millivolts below the VRM output.

### CPU SOC Voltage (setting)

- **What it is:** Powers the System on Chip: memory controller, Infinity Fabric, PCIe, USB, and integrated graphics.
- **HWiNFO64:** `CPU SOC` in the **ASUS PRIME X670E-PRO WIFI (Nuvoton NCT6799D)** group. Your screenshot shows 1.272 V (minimum 1.264 V, which equals the BIOS reading).
- **Default:** Auto. About 1.0 to 1.05 V at JEDEC memory speeds; EXPO at DDR5-6000 commonly raises it to about 1.2 to 1.3 V.
- **Typical safe range:** 1.0 to 1.3 V.
- **Hard limit:** AMD and ASUS cap SOC at **1.3 V** in current BIOS versions. Higher SOC voltage on early AM5 BIOS releases damaged CPUs.
- **Notes:** Higher memory speeds and tight timings may need more SOC. Your 1.264 V is on the higher side of normal, but within the limit.

### SOC Local Voltage Reading (reading)

- **What it is:** The measured SOC voltage. It is normally slightly below the set or requested value.
- **HWiNFO64:** `CPU VDDCR_SOC Voltage (SVI3 TFN)` in the **CPU [#0]: AMD Ryzen 5 7600X: Enhanced** group. Your screenshot shows 1.241 V, within 1 mV of the BIOS reading.

### CPU VDDIO / MC Voltage (setting + reading)

- **What it is:** Voltage for the memory controller's I/O interface (also called VDDIO_MEM). It handles signalling between the CPU and the RAM.
- **HWiNFO64:** `CPU VDDIO / MC` in the **ASUS PRIME X670E-PRO WIFI (Nuvoton NCT6799D)** group.
- **Default:** About 1.1 V at JEDEC speeds. With EXPO, it usually follows DRAM VDDQ (for example 1.35 to 1.40 V).
- **Typical safe range:** 1.1 to 1.4 V.
- **Notes:** Keep it equal to or slightly above DRAM VDDQ. Your manual 1.38 V is now 10 mV below your 1.39 V DRAM VDD/VDDQ, but the reading (1.392 V) sits about 2 mV above VDDQ, so the effective value is on target. The reading runs about 12 mV above the setting, the same as before the BIOS update. If you want the setting to match VDDQ exactly, 1.39 V would do that.

---

## Part 2: Memory Voltages (Ai Tweaker page)

![Ai Tweaker page: Misc Voltage through VDDG IOD Voltage](.github/images/bios/ai-2.webp)

### Misc Voltage (setting + reading)

- **What it is:** An auxiliary rail (VDD_MISC) feeding miscellaneous on-die blocks, including parts related to memory clocks and Infinity Fabric.
- **HWiNFO64:** `VMISC` in the **ASUS PRIME X670E-PRO WIFI (Nuvoton NCT6799D)** group (1.120 V, the same as the BIOS reading). The **CPU [#0]: AMD Ryzen 5 7600X: Enhanced** group also has `CPU VDD_MISC Voltage (SVI3 TFN)` (1.100 V), the CPU-side reading of this rail.
- **Default:** Auto, about 1.1 V.
- **Typical range:** about 1.0 to 1.2 V.
- **Notes:** Rarely needs adjustment. Leave on Auto unless you are doing advanced memory tuning.

### VDDP Voltage (setting)

- **What it is:** A CPU-internal rail that supports the memory PHY and fabric logic.
- **HWiNFO64:** No matching sensor found in the screenshot.
- **Default:** Auto, about 0.8 V.
- **Typical range:** about 0.8 to 1.0 V.
- **Notes:** An advanced memory-stability setting. Leave on Auto.

### High DRAM Voltage Mode (setting)

- **What it is:** Unlocks the higher DRAM voltage range on the board.
- **Options:** Auto, Enabled, Disabled.
- **Default:** Auto.
- **Notes:** Only relevant if you plan to run DRAM voltage above the standard range. Leave on Auto otherwise.

### DRAM VDD Voltage (setting)

- **What it is:** The main supply voltage for the DRAM chips themselves (cells, core logic).
- **HWiNFO64:** `VDD (SWA) Voltage` in each **DDR5 DIMM [#n]** group (1.395 V on both of your modules). It is read by the DIMM's own PMIC, and PMIC readings move in 15 mV steps (note 1.380, 1.395 and 1.410 V in your screenshot), so don't compare them to the BIOS value more finely than that.
- **Default:** 1.10 V (JEDEC DDR5 standard). EXPO and XMP kits usually set 1.25 to 1.40 V depending on speed.
- **Typical safe range:** 1.1 to 1.4 V for daily use. Some enthusiasts go up to about 1.45 V with active cooling.
- **Notes:** Your 1.38 V is consistent with a DDR5-6000 EXPO profile. DDR5 has on-module voltage regulation (PMIC), so heat on the DIMMs matters. Consider airflow over the RAM if you raise it.

### DRAM VDDQ Voltage (setting)

- **What it is:** The voltage for the DRAM's I/O (data lines).
- **HWiNFO64:** `VDDQ (SWB) Voltage` in each **DDR5 DIMM [#n]** group (1.410 V in your screenshot, a PMIC reading with the same 15 mV steps as VDD).
- **Default:** 1.10 V JEDEC; EXPO typically sets it equal to VDD.
- **Typical safe range:** 1.1 to 1.4 V.
- **Notes:** Usually kept equal to VDD. It is a tuning variable for high speeds.

### VDDG CCD Voltage (setting)

- **What it is:** Voltage for the Infinity Fabric link between each CPU chiplet (CCD) and the I/O die.
- **HWiNFO64:** No matching sensor found in the screenshot.
- **Default:** Auto, typically around 0.9 to 1.0 V. Some boards and BIOS versions apply about 1.06 V when memory is overclocked.
- **Typical range:** about 0.85 to 1.1 V.
- **Notes:** Mostly helps with fabric stability at high FCLK or memory speeds. Leave as is unless troubleshooting.

### VDDG IOD Voltage (setting)

- **What it is:** Voltage for the I/O die side of the same Infinity Fabric link.
- **HWiNFO64:** No matching sensor found in the screenshot.
- **Default:** Auto, typically around 0.9 to 1.0 V.
- **Typical range:** about 0.85 to 1.1 V.
- **Notes:** Works together with VDDG CCD.

---

## Part 3: Advanced Memory Voltages (sub-menu)

![Ai Tweaker > Advanced Memory Voltages sub-menu](.github/images/bios/ai-1.webp)

### PMIC Force Continuous Current Mode (setting)

- **What it is:** Forces the DIMM's power management IC to stay in continuous conduction mode instead of switching modes at light loads.
- **HWiNFO64:** No voltage sensor, but each **DDR5 DIMM [#n]** group has `PMIC High Temperature`, `PMIC Over Voltage` and `PMIC Under Voltage` status flags (all "No" in your screenshot).
- **Options:** Auto, Enabled, Disabled.
- **Default:** Auto.
- **Notes:** Can improve stability or voltage ripple at high speeds, at a small efficiency cost. Leave on Auto.

### PMIC Voltages (setting)

- **What it is:** Controls whether all DIMM PMICs share the same voltage settings.
- **Options:** Auto, Sync All PMICs, Unsync All PMICs.
- **Default:** Sync All PMICs (or Auto, which behaves the same).
- **Notes:** Unsync lets you set each module separately. Only useful in advanced tuning.

### SPD HUB VLDO (1.8 V) (setting)

- **What it is:** The supply voltage for the SPD hub, the small chip on each DIMM that stores the module's configuration and handles sensors.
- **HWiNFO64:** `1.8V VOUT` in each **DDR5 DIMM [#n]** group (likely match; the PMIC's 1.8 V output, 1.815 V in your screenshot).
- **Default:** 1.8 V (Auto).
- **Typical range:** about 1.7 to 1.9 V.
- **Notes:** Leave on Auto.

### SPD HUB VDDIO (1.0 V) (setting)

- **What it is:** The I/O voltage for the SPD hub.
- **HWiNFO64:** `1.0V VOUT` in each **DDR5 DIMM [#n]** group (likely match; the PMIC's 1.0 V output, 1.005 V in your screenshot).
- **Default:** 1.0 V (Auto).
- **Typical range:** about 0.9 to 1.1 V.
- **Notes:** Leave on Auto.

### Memory VDD Voltage / Memory VDDQ Voltage (setting)

- **What they are:** The same VDD and VDDQ values as on the main page, exposed here for the PMICs. Changing one updates the other.
- **HWiNFO64:** `VDD (SWA) Voltage` and `VDDQ (SWB) Voltage`, as under DRAM VDD and DRAM VDDQ above.
- **Default and range:** See DRAM VDD and DRAM VDDQ above.

### Memory VPP Voltage (setting)

- **What it is:** The wordline pump voltage. It drives the row activation circuitry inside the DRAM.
- **HWiNFO64:** `VPP (SWC) Voltage` in each **DDR5 DIMM [#n]** group (1.800 V in your screenshot).
- **Default:** 1.80 V.
- **Typical range:** 1.8 to 2.0 V. Many daily setups stay at 1.8 V.
- **Notes:** Slightly increasing VPP can help stability at very tight timings, but most users never need to.

### Memory Voltage Switching Frequency (setting)

- **What it is:** How fast the DIMM's PMIC switches its internal regulator.
- **Default:** Auto.
- **Notes:** Higher frequency gives smoother voltage but generates more heat. Leave on Auto.

### Memory Current Capability (setting)

- **What it is:** Sets the current limit the DIMM's PMIC can deliver.
- **Default:** Auto (typically 100%).
- **Typical options:** 100% to about 140% in steps.
- **Notes:** Raising it can help stability at high memory voltage or speed, but it is another source of extra heat.

---

## Quick Reference Table

| Voltage          | Default / Auto                             | Typical Safe Range       | Hard Limit / Caution                     | HWiNFO64 sensor                    |
| ---------------- | ------------------------------------------ | ------------------------ | ---------------------------------------- | ---------------------------------- |
| VRM Core Voltage | Dynamic (0.3 to 1.3 V)                     | 0.9 to 1.35 V under load | Avoid sustained values above about 1.4 V | `Vcore` (Nuvoton group)            |
| Core VID         | Dynamic                                    | 0.4 to 1.5 V             | Request only                             | `Core VIDs` (CPU group)            |
| CPU SOC          | 1.0 to 1.05 V (JEDEC), 1.2 to 1.3 V (EXPO) | 1.0 to 1.3 V             | **1.3 V max**                            | `CPU SOC` (Nuvoton group)          |
| CPU VDDIO / MC   | 1.1 V (JEDEC), about 1.35 V (EXPO)         | 1.1 to 1.4 V             | Keep near VDDQ                           | `CPU VDDIO / MC` (Nuvoton group)   |
| Misc Voltage     | about 1.1 V                                | 1.0 to 1.2 V             | Leave on Auto                            | `VMISC` (Nuvoton group)            |
| VDDP             | about 0.8 V                                | 0.8 to 1.0 V             | Leave on Auto                            | None found                         |
| VDDG CCD         | about 0.9 to 1.0 V                         | 0.85 to 1.1 V            | Leave on Auto                            | None found                         |
| VDDG IOD         | about 0.9 to 1.0 V                         | 0.85 to 1.1 V            | Leave on Auto                            | None found                         |
| DRAM VDD         | 1.10 V JEDEC, 1.25 to 1.40 V EXPO          | 1.1 to 1.4 V             | About 1.45 V with active cooling         | `VDD (SWA) Voltage` (DIMM groups)  |
| DRAM VDDQ        | 1.10 V JEDEC, same as VDD for EXPO         | 1.1 to 1.4 V             | Keep equal to VDD                        | `VDDQ (SWB) Voltage` (DIMM groups) |
| SPD HUB VLDO     | 1.8 V                                      | 1.7 to 1.9 V             | Leave on Auto                            | `1.8V VOUT` (DIMM groups, likely)  |
| SPD HUB VDDIO    | 1.0 V                                      | 0.9 to 1.1 V             | Leave on Auto                            | `1.0V VOUT` (DIMM groups, likely)  |
| Memory VPP       | 1.8 V                                      | 1.8 to 2.0 V             | Leave at 1.8 V unless needed             | `VPP (SWC) Voltage` (DIMM groups)  |

---

## Finding them in HWiNFO64

In HWiNFO64's **Sensors** window these rails appear under three groups:

- **ASUS PRIME X670E-PRO WIFI (Nuvoton NCT6799D)**: readings from the board's own sensor chip (`Vcore`, `CPU SOC`, `CPU VDDIO / MC`, `VMISC`). These appear to match the plain voltage readings in the BIOS.
- **CPU [#0]: AMD Ryzen 5 7600X: Enhanced**: readings the CPU reports through SVI3 telemetry, with names ending in `(SVI3 TFN)`. These appear to match the BIOS "Local Voltage Reading" rows.
- **DDR5 DIMM [#n]**: one group per installed module, with readings from that module's PMIC.

![HWiNFO64 Sensors window](.github/images/hwinfo/hwinfo-3-EDIT.png)

Notes:

- HWiNFO64 doesn't document ASUS's BIOS labels. The matches above come from the sensor names and from comparing values, which agree closely for SOC, VDDIO / MC and Misc. Core voltage and the SPD hub rails are the least certain.
- HWiNFO64 values in the screenshot were taken under load, and the BIOS values at idle, so core voltages won't match.
- VDDP, VDDG CCD and VDDG IOD have no matching sensor in the screenshot. HWiNFO64 may not expose them, or they may be among the hidden values.

---

## General Tips

1. **Change one thing at a time** and test for stability (for example with OCCT or TestMem5) before changing the next setting.
2. **Heat matters.** Check CPU temperatures and DIMM temperatures after raising memory voltage or current.
3. **Auto is a good default.** The motherboard and CPU already tune most of these rails well for stock use.
4. **Use the manual's maximums as a ceiling, not a target.** Safe daily limits are lower than what the BIOS will let you enter.
5. **Reset if unstable.** Use _Load Optimized Defaults_ in the Exit tab, or the Clear CMOS button on the back I/O panel.

> **Disclaimer:** The ranges above are general guidance for AM5 platforms and can differ between CPU models, BIOS versions, and memory kits. Always check your hardware's official specifications before changing voltages.

# Memory slots

| Board label | dmidecode name    | I2C address | Status | HWiNFO64 group                       |
| ----------- | ----------------- | ----------- | ------ | ------------------------------------ |
| DIMM_A1     | Channel A, DIMM 0 | 0x50        | Empty  | None (empty)                         |
| **DIMM_A2** | Channel A, DIMM 1 | **0x51**    | 16 GiB | DDR5 DIMM [#1] (P0 CHANNEL A/DIMM 1) |
| DIMM_B1     | Channel B, DIMM 0 | 0x52        | Empty  | None (empty)                         |
| **DIMM_B2** | Channel B, DIMM 1 | **0x53**    | 16 GiB | DDR5 DIMM [#3] (P0 CHANNEL B/DIMM 1) |

![](.github/images/dimm_slots.png)

```shell
sudo dmidecode -t memory | grep -E "Locator|Size"
       Size: No Module Installed
       Locator: DIMM 0
       Bank Locator: P0 CHANNEL A
       ---
       Size: 16 GiB
       Locator: DIMM 1
       Bank Locator: P0 CHANNEL A
       Non-Volatile Size: None
       Volatile Size: 16 GiB
       Cache Size: None
       Logical Size: None
       ---
       Size: No Module Installed
       Locator: DIMM 0
       Bank Locator: P0 CHANNEL B
       ---
       Size: 16 GiB
       Locator: DIMM 1
       Bank Locator: P0 CHANNEL B
       Non-Volatile Size: None
       Volatile Size: 16 GiB
       Cache Size: None
       Logical Size: None
```
