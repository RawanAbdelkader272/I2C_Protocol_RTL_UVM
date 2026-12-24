# wave.do - I2C_Master bench (called by run.do)
view wave
catch {delete wave *}

# command names instead of numbers (encoding of the cmd port)
radix define I2C_CMD {
    2'b00 "START",
    2'b01 "STOP",
    2'b10 "WRITE",
    2'b11 "READ",
    -default hexadecimal
}

# ---- clock / reset ----
add wave -noupdate -divider {CLOCK / RESET}
add wave -noupdate -label {clk} -color Gray70 /I2C_Master_top/clk
add wave -noupdate -label {rst_n} -color Orange /I2C_Master_top/master_if/rst_n

# ---- command port ----
add wave -noupdate -divider {COMMAND PORT}
add wave -noupdate -label {cmd_valid} -color Yellow /I2C_Master_top/master_if/cmd_valid
add wave -noupdate -label {cmd_ready} -color Cyan /I2C_Master_top/master_if/cmd_ready
add wave -noupdate -label {cmd} -color Yellow -radix I2C_CMD /I2C_Master_top/master_if/cmd
add wave -noupdate -label {wdata} -color Yellow -radix hexadecimal /I2C_Master_top/master_if/wdata
add wave -noupdate -label {ack_out} -color Yellow /I2C_Master_top/master_if/ack_out
add wave -noupdate -label {done} -color Cyan /I2C_Master_top/master_if/done
add wave -noupdate -label {rdata} -color Cyan -radix hexadecimal /I2C_Master_top/master_if/rdata
add wave -noupdate -label {ack_in} -color Cyan /I2C_Master_top/master_if/ack_in

# ---- i2c bus ----
add wave -noupdate -divider {I2C BUS}
add wave -noupdate -label {SCL} -color Cyan /I2C_Master_top/scl
add wave -noupdate -label {SDA} -color Cyan /I2C_Master_top/sda

# ---- who pulls the bus low ----
add wave -noupdate -divider {WHO PULLS THE BUS LOW}
add wave -noupdate -label {master SCL} /I2C_Master_top/master_if/dut_scl_oe
add wave -noupdate -label {master SDA} /I2C_Master_top/master_if/dut_sda_oe
add wave -noupdate -label {bench slave SCL} -color Yellow /I2C_Master_top/master_if/tb_scl_oe
add wave -noupdate -label {bench slave SDA} -color Yellow /I2C_Master_top/master_if/tb_sda_oe

# ---- master ----
add wave -noupdate -divider {MASTER}
add wave -noupdate -label {running command} -radix I2C_CMD /I2C_Master_top/DUT/cur_cmd
add wave -noupdate -label {busy} /I2C_Master_top/DUT/busy
add wave -noupdate -label {bus_owned} /I2C_Master_top/DUT/bus_owned
add wave -noupdate -label {quarter} -radix unsigned /I2C_Master_top/DUT/quarter
add wave -noupdate -label {bit (8 = ACK)} -radix unsigned /I2C_Master_top/DUT/bitn
add wave -noupdate -label {shift register} -radix hexadecimal /I2C_Master_top/DUT/sh

# ---- assertions ----
add wave -noupdate -divider {ASSERTIONS}
add wave -noupdate -label {B1 SDA stable} /I2C_Master_top/bus_sva/a_sda_stable
add wave -noupdate -label {B2 SCL idle high} /I2C_Master_top/bus_sva/a_scl_idle_high
add wave -noupdate -label {B3 tLOW} /I2C_Master_top/bus_sva/a_t_low
add wave -noupdate -label {B3 tHIGH} /I2C_Master_top/bus_sva/a_t_high
add wave -noupdate -label {B4 tHD;STA} /I2C_Master_top/bus_sva/a_t_hd_sta
add wave -noupdate -label {B5 tBUF} /I2C_Master_top/bus_sva/a_t_buf
add wave -noupdate -label {B6 tSU;DAT} /I2C_Master_top/bus_sva/a_t_su_dat
add wave -noupdate -label {B7 tHD;DAT} /I2C_Master_top/bus_sva/a_t_hd_dat
add wave -noupdate -label {B8 no X} /I2C_Master_top/bus_sva/a_no_unknown
add wave -noupdate -label {M1 done pulse} /I2C_Master_top/DUT/master_sva/a_done_pulse
add wave -noupdate -label {M2 dropped command} /I2C_Master_top/DUT/master_sva/a_dropped_cmd
add wave -noupdate -label {M3 idle released} /I2C_Master_top/DUT/master_sva/a_idle_released
add wave -noupdate -label {M4 SCL owner} /I2C_Master_top/DUT/master_sva/a_scl_owner
add wave -noupdate -label {M5 SDA with SCL low} /I2C_Master_top/DUT/master_sva/a_sda_change_scl_low
add wave -noupdate -label {M6 waits for SCL} /I2C_Master_top/DUT/master_sva/a_stretch_wait
add wave -noupdate -label {M7 bit range} /I2C_Master_top/DUT/master_sva/a_bitn_range
add wave -noupdate -label {M8 byte length} /I2C_Master_top/DUT/master_sva/a_byte_length

# ---- window settings ----
configure wave -namecolwidth 230
configure wave -valuecolwidth 90
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -timelineunits ns
update
