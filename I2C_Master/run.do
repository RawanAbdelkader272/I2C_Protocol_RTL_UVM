# run.do - I2C_Master bench
# In Questa: File > Change Directory > this folder, then type: do run.do

# ---- 1. bring the shared files into this folder ----
# Questa works in one flat folder. Files of src_files.list that belong to another
# folder of the project are copied here first. Change the originals, not the copies.
set shared_folders {../I2C_Common}

if {![file exists src_files.list]} {
    error "Wrong folder: [pwd]. Change to the I2C_Master folder first, then type: do run.do"
}
set fp [open src_files.list]
set lines [split [read $fp] "\n"]
close $fp

set missing {}
foreach line $lines {
    set name [string trim $line]
    if {$name eq "" || [string match "//*" $name]} { continue }
    foreach folder $shared_folders {
        set original $folder/$name
        if {![file exists $original]} { continue }
        if {[file exists $name] && [file mtime $name] > [file mtime $original]} {
            error "$name was changed here, but it is a copy. Make the change in $original, delete the copy, and run again."
        }
        file copy -force $original $name
    }
    if {![file exists $name]} { lappend missing $name }
}
if {[llength $missing] > 0} {
    error "Files missing in [pwd]: [join $missing {, }]"
}

# ---- 2. compile and run ----
catch {quit -sim}
vlib work
vlog -f src_files.list +cover -covercells
vsim -coverage -voptargs="+acc +cover=bcfst" work.I2C_Master_top -classdebug -uvmcontrol=all -logfile I2C_Master.log
if {[catch {do wave.do} msg]} { echo "wave.do: $msg" }

# before run -all: UVM ends the simulation with $finish, and lines after it may never run
coverage save I2C_Master.ucdb -onexit
run -all
catch {wave zoom range 0ns 15000ns}

# ---- 3. coverage report: type these two lines after the run ----
# quit -sim
# vcover report I2C_Master.ucdb -details -annotate -all -output I2C_Master_coverage.txt
