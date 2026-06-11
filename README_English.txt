PSOFittingGUI Redesigned English Version v8
==========================================

Run PSOFittingGUI.m in MATLAB.

This version keeps the existing calculation workflow and core functions unchanged, and mainly updates the GUI layout and visualization behavior:
- English GUI text and English OK button for the wake-to-impedance completion dialog.
- Peak markers are shown on the Fit Range page.
- PSO iteration preview keeps only the latest current-best wake curve to avoid accumulating graphics objects.
- Fit Range / PSO / Broadband / Results tables use larger fonts.
- Fit Range controls are regrouped for clearer spacing.
- Plot area is moved upward by reducing the upper panel height.
- Abs impedance label is displayed as Abs Z with proper subscript.

Saved final results:
- trapped_mode_parameters.xlsx
- broadband_factors.xlsx, if broadband factors were calculated
- impedance_fit.png
- wake_fit.png


v9 layout update
================
- Main workspace is split horizontally: left controls/tables use 60% width and right plots use 40% width.
- Wake and impedance plots are stacked on the right side: wake on top and impedance on bottom.
- After PSO fitting, impedance-axis limits are computed from both the initial impedance and the fitted impedance, so high fitted peaks remain fully visible.
- On the Files page, the left file labels are merged into Wake Browse and Impedance Browse buttons. The original right-side browse buttons are removed.
- The impedance source / wake-to-impedance conversion controls are moved below the bunch-length and unit settings, before Load Data.
