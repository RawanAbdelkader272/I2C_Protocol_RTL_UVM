# wave.do - I2C_Slave bench (called by run.do)
view wave
catch {delete wave *}

# ---- clock / reset ----
add wave -noupdate -divider {CLOCK / RESET}
add wave -noupdate -label {clk} -color Gray70 /I2C_Slave_top/clk
add wave -noupdate -label {rst_n} -color Orange /I2C_Slave_top/slave_if/rst_n

# ---- i2c bus ----
add wave -noupdate -divider {I2C BUS}
add wave -noupdate -label {SCL} -color Cyan /I2C_Slave_top/scl
add wave -noupdate -label {SDA} -color Cyan /I2C_Slave_top/sda

# ---- who pulls the bus low ----
add wave -noupdate -divider {WHO PULLS THE BUS LOW}
add wave -noupdate -label {bench master SCL} -color Yellow /I2C_Slave_top/slave_if/tb_scl_oe
add wave -noupdate -label {bench master SDA} -color Yellow /I2C_Slave_top/slave_if/tb_sda_oe
add wave -noupdate -label {register slave SDA} /I2C_Slave_top/slave_if/reg_sda_oe
add wave -noupdate -label {FIFO slave SCL (stretch)} /I2C_Slave_top/slave_if/fifo_scl_oe
add wave -noupdate -label {FIFO slave SDA} /I2C_Slave_top/slave_if/fifo_sda_oe

# ---- register slave ----
add wave -noupdate -divider {REGISTER SLAVE}
add wave -noupdate -label {state} /I2C_Slave_top/DUT_REG/u_protocol_engine/state
add wave -noupdate -label {bit count} -radix unsigned /I2C_Slave_top/DUT_REG/u_protocol_engine/bitcnt
add wave -noupdate -label {pointer} -radix unsigned /I2C_Slave_top/DUT_REG/ptr
add wave -noupdate -label {registers 0..6} -radix hexadecimal /I2C_Slave_top/DUT_REG/regs

# ---- fifo slave ----
add wave -noupdate -divider {FIFO SLAVE}
add wave -noupdate -label {state} /I2C_Slave_top/DUT_FIFO/u_protocol_engine/state
add wave -noupdate -label {bit count} -radix unsigned /I2C_Slave_top/DUT_FIFO/u_protocol_engine/bitcnt
add wave -noupdate -label {fill level} -radix unsigned /I2C_Slave_top/DUT_FIFO/count
add wave -noupdate -label {full} /I2C_Slave_top/DUT_FIFO/full
add wave -noupdate -label {empty} /I2C_Slave_top/DUT_FIFO/empty
add wave -noupdate -label {memory} -radix hexadecimal /I2C_Slave_top/DUT_FIFO/mem

# ---- assertions ----
add wave -noupdate -divider {ASSERTIONS}
add wave -noupdate -label {B1 SDA stable} /I2C_Slave_top/bus_sva/a_sda_stable
add wave -noupdate -label {B2 SCL idle high} /I2C_Slave_top/bus_sva/a_scl_idle_high
add wave -noupdate -label {B3 tLOW} /I2C_Slave_top/bus_sva/a_t_low
add wave -noupdate -label {B3 tHIGH} /I2C_Slave_top/bus_sva/a_t_high
add wave -noupdate -label {B4 tHD;STA} /I2C_Slave_top/bus_sva/a_t_hd_sta
add wave -noupdate -label {B5 tBUF} /I2C_Slave_top/bus_sva/a_t_buf
add wave -noupdate -label {B6 tSU;DAT} /I2C_Slave_top/bus_sva/a_t_su_dat
add wave -noupdate -label {B7 tHD;DAT} /I2C_Slave_top/bus_sva/a_t_hd_dat
add wave -noupdate -label {B8 no X} /I2C_Slave_top/bus_sva/a_no_unknown
add wave -noupdate -label {S6 stretch cause} /I2C_Slave_top/DUT_FIFO/u_protocol_engine/slave_sva/g_stretch/a_stretch_cause
add wave -noupdate -label {S7 stretch length} /I2C_Slave_top/DUT_FIFO/u_protocol_engine/slave_sva/g_stretch/a_stretch_length

# ---- window settings ----
configure wave -namecolwidth 230
configure wave -valuecolwidth 90
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -timelineunits ns
update
