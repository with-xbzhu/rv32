set xdc_config {{/data/rv32/vivado/constraint/constraint.xdc true true}}

# Run in Vivado Tcl Console after opening an RTL project.
# Each entry: {absolute XDC path, synthesis flag, implementation flag}.
# Example: {{D:/timing.xdc true true} {E:/pins.xdc false true}}
# Use inner braces around a path containing spaces.

apply {{config} {
    set constrset [current_fileset -constrset]

    # Validate all listed files before modifying the project.
    if {![llength $config]} {
        error "No constraint files configured"
    }
    foreach entry $config {
        if {[llength $entry] != 3} {
            error "Expected {path synthesis implementation}: $entry"
        }
        lassign $entry path synth impl
        if {![file isfile $path]} {
            error "Constraint file not found: $path"
        }
        if {![string is boolean -strict $synth] ||
            ![string is boolean -strict $impl]} {
            error "Invalid usage flags: $entry"
        }
    }

    set count 0

    foreach entry $config {
        lassign $entry path synth impl
        set path [file normalize $path]
        set name [file tail $path]

        # Locate an existing entry to make repeated sourcing safe.
        set obj {}
        foreach candidate [get_files -quiet -of_objects $constrset] {
            if {[file normalize [get_property NAME $candidate]] eq $path} {
                set obj $candidate
                break
            }
        }
        if {$obj eq ""} {
            set obj [add_files -norecurse -fileset $constrset [list $path]]
        }

        set_property USED_IN_SYNTHESIS $synth $obj
        set_property USED_IN_IMPLEMENTATION $impl $obj

        incr count
        puts "INFO: $name (Synthesis=$synth, Implementation=$impl)"
    }

    puts "INFO: $count constraint files registered in $constrset."
}} $xdc_config
