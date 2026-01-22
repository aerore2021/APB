`timescale 1ns / 1ps
module tb_apb_slave;

    reg pclk;
    reg presetn;

    reg psel;
    reg penable;
    reg pwrite;
    reg [31:0] paddr;
    reg [31:0] pwdata;
    reg [3:0] pstrb;

    wire [31:0] prdata;
    wire pready;
    wire pslverr;



    // Instantiate the APB Slave module
    APB_SLAVE dut (
        .pclk(pclk),
        .presetn(presetn),
        .psel(psel),
        .penable(penable),
        .pwrite(pwrite),
        .paddr(paddr),
        .pwdata(pwdata),
        .pstrb(pstrb),
        .prdata(prdata),
        .pready(pready),
        .pslverr(pslverr)
    );

    // Clock generation
    initial begin
        pclk = 0;
        forever #5 pclk = ~pclk; // 10 time units clock period
    end

    // Reset 
    initial begin
        presetn = 0;
        #15;
        presetn = 1;
    end

    // Tasks for APB read and write operations
    task apb_write;
        input [31:0] addr;
        input [31:0] data;
        begin
            // Setup phase
            @(posedge pclk);
            psel = 1;
            penable = 0;
            pwrite = 1;
            paddr = addr;
            pwdata = data;
            pstrb = 4'b1111; // Enable all bytes

            // Access phase
            @(posedge pclk);
            penable = 1;

            // Deassert signals
            @(posedge pclk);
            psel = 0;
            penable = 0;
        end
    endtask
    
    task apb_read;
        input [31:0] addr;
        output [31:0] data;
        begin
            // Setup phase
            @(posedge pclk);
            psel = 1;
            penable = 0;
            pwrite = 0;
            paddr = addr;
            pstrb = 4'b0000; // No byte enables for read

            // Access phase
            @(posedge pclk);
            penable = 1;
            // Sample data shortly after ACCESS posedge to avoid NBA race
            #1;
            data = prdata;

            // Deassert signals on next cycle
            @(posedge pclk);
            psel = 0;
            penable = 0;
        end
    endtask

    // Test sequence
    reg [31:0] read_data;
    initial begin
        $dumpfile("tb_apb_slave.vcd");
        $dumpvars(0, tb_apb_slave);
        wait(presetn == 1);
        #15;

        // Write operation
        $display("== Write Test ==");
        apb_write(32'h0000_0000, 32'hDEAD_BEEF);
        apb_write(32'h0000_0004, 32'h12345678);
        apb_write(32'h0000_0008, 32'h87654321);

        // Read operation
        $display("== Read Test ==");
        apb_read(32'h0000_0000, read_data);
        $display("Read Data from 0x00000000: %h", read_data);
        apb_read(32'h0000_0004, read_data);
        $display("Read Data from 0x00000004: %h", read_data);
        apb_read(32'h0000_0008, read_data);
        $display("Read Data from 0x00000008: %h", read_data);

        // Test fault access
        $display("== Fault Access Test ==");
        apb_read(32'hFFFF_FFFF, read_data);
        $display("Read Data from 0xFFFFFFFF: %h", read_data);

        #20;
        $finish;
    end
endmodule