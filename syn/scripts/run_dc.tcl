# ============================================================
# 1. Project Configuration
# ============================================================

set TOP soc_top

set ROOT [file normalize \
    [file join [file dirname [info script]] ../..]]

set SYN_DIR $ROOT/syn

file mkdir $SYN_DIR/work
file mkdir $SYN_DIR/reports
file mkdir $SYN_DIR/outputs
file mkdir $SYN_DIR/logs


# ============================================================
# 2. Technology Library
# ============================================================

set LIB_DIR /your/path/to/library

set SLOW_LIB $LIB_DIR/slow.db
set FAST_LIB $LIB_DIR/fast.db

set_app_var search_path [concat $search_path [list \
    $LIB_DIR \
    $ROOT/include \
    $ROOT/rtl \
]]

set_app_var target_library [list $SLOW_LIB]

set_app_var link_library [concat \
    [list *] \
    $target_library \
]

set_min_library $SLOW_LIB -min_version $FAST_LIB


# ============================================================
# 3. Read RTL
# ============================================================

define_design_lib WORK -path $SYN_DIR/work

set RTL_FILES [lsort [split \
    [exec find $ROOT/rtl -type f -name "*.v"] \
    "\n"]]

analyze -format verilog -library WORK $RTL_FILES

elaborate $TOP -library WORK

current_design $TOP

link


# ============================================================
# 4. Check Design
# ============================================================

check_design


# ============================================================
# 5. Timing Constraints
# ============================================================

source $SYN_DIR/constraints/soc.sdc

check_timing


# ============================================================
# 6. Logic Synthesis
# ============================================================

compile_ultra -no_autoungroup


# ============================================================
# 7. Post-Synthesis Check
# ============================================================

check_design

check_timing


# ============================================================
# 8. Generate Reports
# ============================================================

report_qor \
    > $SYN_DIR/reports/qor.rpt

report_area -hierarchy \
    > $SYN_DIR/reports/area.rpt

report_timing -delay_type max -max_paths 20 \
    > $SYN_DIR/reports/timing_max.rpt

report_timing -delay_type min -max_paths 20 \
    > $SYN_DIR/reports/timing_min.rpt

report_constraint -all_violators \
    > $SYN_DIR/reports/constraint.rpt

report_power \
    > $SYN_DIR/reports/power.rpt


# ============================================================
# 9. Export Netlist
# ============================================================

change_names -rules verilog -hierarchy

write -format verilog -hierarchy \
    -output $SYN_DIR/outputs/${TOP}_mapped.v

write -format ddc -hierarchy \
    -output $SYN_DIR/outputs/${TOP}.ddc

write_sdc \
    $SYN_DIR/outputs/${TOP}_mapped.sdc

exit