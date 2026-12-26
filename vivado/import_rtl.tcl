set filelist {/mnt/hgfs/share/rv32/filelist/soc.f}
set top_module soc_top

# Run in Vivado Tcl Console after opening an RTL project.
# Relative entries in the filelist resolve against its containing directory.

apply {{filelist top_module} {
    set filelist [file normalize $filelist]
    set root [file dirname [file dirname $filelist]]
    set srcset [current_fileset]

    if {![file isfile $filelist]} {
        error "Filelist not found: $filelist"
    }

    set fp [open $filelist r]
    set contents [read $fp]
    close $fp

    set incdirs {}
    set rtl_files {}

    # One source or +incdir+ entry per line, relative to the filelist.
    foreach line [split $contents "\n"] {
        set line [string trim $line]
        if {$line eq "" || [string match "#*" $line] ||
            [string match "//*" $line]} {
            continue
        }

        if {[string match "+incdir+*" $line]} {
            set path [string trim [string range $line 8 end] "\""]
            set path [file normalize [file join $root $path]]
            if {![file isdirectory $path]} {
                error "Include directory not found: $path"
            }
            lappend incdirs $path
        } else {
            set path [string trim $line "\""]
            set path [file normalize [file join $root $path]]
            if {![file isfile $path]} {
                error "RTL file not found: $path"
            }
            lappend rtl_files $path
        }
    }

    if {![llength $rtl_files]} {
        error "No RTL files found in $filelist"
    }

    # Keep any existing project sources and include directories.
    set existing {}
    foreach obj [get_files -quiet -of_objects $srcset] {
        lappend existing [file normalize [get_property NAME $obj]]
    }
    set new_files {}
    foreach path $rtl_files {
        if {$path ni $existing} {
            lappend new_files $path
            lappend existing $path
        }
    }
    if {[llength $new_files]} {
        add_files -norecurse -fileset $srcset $new_files
    }

    set merged_incdirs [get_property INCLUDE_DIRS $srcset]
    foreach dir $incdirs {
        if {$dir ni $merged_incdirs} {
            lappend merged_incdirs $dir
        }
    }
    set_property INCLUDE_DIRS $merged_incdirs $srcset
    if {$top_module ne ""} {
        set_property TOP $top_module $srcset
    }
    update_compile_order -fileset $srcset

    puts "INFO: Loaded [llength $rtl_files] RTL entries ([llength $new_files] new)."
}} $filelist $top_module
