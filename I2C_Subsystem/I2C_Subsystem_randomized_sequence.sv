////////////////////////////////////////////////////////////////////////////////
// Module-Name: I2C_Subsystem_randomized_sequence
// One random, legal transfer per start through the DUT master: random
// device (register, FIFO, or an address nobody owns), direction, length and
// data, ending with STOP or a repeated START. A rare reset instead.
////////////////////////////////////////////////////////////////////////////////

package I2C_Subsystem_randomized_sequence_pkg;

    // Import UVM and related packages
    import uvm_pkg::*;
    import I2C_shared_pkg::*;
    import I2C_Master_base_sequence_pkg::*;
    `include "uvm_macros.svh"

    // I2C_Subsystem randomized sequence class
    class I2C_Subsystem_randomized_sequence_class extends I2C_Master_base_sequence_class;

        // Factory registration
        `uvm_object_utils(I2C_Subsystem_randomized_sequence_class)

        rand device_e     device;
        rand bit [6:0]    addr;
        rand bit          rw;           // 1 = read
        rand bit [7:0]    data [];      // write bytes (register slave: data[0] is the pointer)
        rand int unsigned count;        // read bytes
        rand bit          stop;         // 0 = next transfer starts with a repeated START
        rand bit          do_reset;

        constraint c_device {
            device dist {DEV_REG := 45, DEV_FIFO := 45, DEV_NONE := 10};
        }

        // a normal address (0x08..0x77) that no slave owns; post_randomize puts the
        // slave's own address here when a slave is selected
        constraint c_addr {
            addr inside {[7'h08:7'h77]};
            addr != REG_ADDR;
            addr != FIFO_ADDR;
        }

        // set after the solver, so the device weights stay exactly as written
        function void post_randomize();
            case (device)
                DEV_REG : addr = REG_ADDR;
                DEV_FIFO: addr = FIFO_ADDR;
                default : ;
            endcase
        endfunction

        constraint c_length {
            data.size() inside {[1:10]};
            count       inside {[1:10]};
        }

        constraint c_data {
            foreach (data[i]) data[i] dist {8'h00 := 10, 8'hFF := 10, [8'h01:8'hFE] :/ 80};
        }

        constraint c_end {
            stop     dist {1'b1 := 80, 1'b0 := 20};
            do_reset dist {1'b0 := 99, 1'b1 := 1};
        }

        // Constructor
        function new(string name = "I2C_Subsystem_randomized_sequence_class");
            super.new(name);
        endfunction //new()

        // Body task
        task body();
            bit [7:0] data_q [$];
            bit [7:0] rd_q   [$];
            if (do_reset) begin
                send_reset();
                return;
            end
            if (!rw) begin
                foreach (data[i]) data_q.push_back(data[i]);
                write_transfer(addr, data_q, stop);
            end else begin
                read_transfer(addr, count, rd_q, stop);
            end
        endtask

    endclass //I2C_Subsystem_randomized_sequence_class

endpackage //I2C_Subsystem_randomized_sequence_pkg
