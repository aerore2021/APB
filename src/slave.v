module APB_SLAVE (
    input pclk, 
    input presetn,

    input psel,             // Slave select
    input penable,          // Enable signal
    input pwrite,           // Write signal
    input [31:0] paddr,     // Address bus
    input [31:0] pwdata,    // Write data bus
    input [3:0] pstrb,      // Byte Write Enables(in APB3+)

    output reg [31:0] prdata,// Read data bus
    output reg pready,       // Ready signal
    output reg pslverr      // Slave error signal
);



// ------------------- STATE MACHINE -------------------

localparam IDLE   = 2'b00;
localparam SETUP  = 2'b01;
localparam ACCESS = 2'b10;

reg [1:0] cur_state, next_state;

always @(posedge pclk or negedge presetn) begin
    if (!presetn) begin 
        cur_state <= IDLE;
    end else begin
        cur_state <= next_state;
    end
end

always @(*) begin 
    next_state = cur_state; // default stay in current state
    case (cur_state)
        IDLE: begin
            if (psel)
                next_state = SETUP;
            else
                next_state = IDLE; 
        end
        SETUP: begin
            if (psel && penable)
                next_state = ACCESS;
            else if (!psel)
                next_state = IDLE;
            else
                next_state = SETUP;
        end
        ACCESS: begin
            if (!psel)
                next_state = IDLE;
            else if (psel && !penable)
                next_state = SETUP;
            else
                next_state = ACCESS;
        end
    endcase
end

// ------------------- STATE MACHINE END -------------------

// ------------------- OUTPUT LOGIC -------------------
reg [31:0] ctrl_reg; // R/W control register, 0x00
reg [31:0] status_reg; // R-only status register, 0x04
reg [31:0] data0_reg; // R/W data0 register, 0x08
reg [31:0] data1_reg; // R/W data1 register, 0x0C

always @(posedge pclk or negedge presetn) begin
    if(!presetn) begin
        ctrl_reg <= 32'd0;
        status_reg <= 32'd0;
        data0_reg <= 32'd0; 
        data1_reg <= 32'd0; 

        prdata <= 32'd0;
        pready <= 1'b0;
        pslverr <= 1'b0;
    end
    else begin
        // default
        pslverr <= 1'b0;
        pready  <= 1'b0;

        // 在 ACCESS 周期（psel && penable）执行一次传输
        if (psel && penable) begin
            pready <= 1'b1;
            if (pwrite) begin
                // write operation（status_reg 只读，忽略对 0x4 的写）
                case (paddr[3:0])
                    4'h0: ctrl_reg  <= pwdata;
                    4'h8: data0_reg <= pwdata;
                    4'hC: data1_reg <= pwdata;
                    4'h4: /* status_reg RO */ begin end
                    default: pslverr <= 1'b1; // Invalid write address
                endcase
            end else begin
                // read operation
                case (paddr[3:0])
                    4'h0: prdata <= ctrl_reg;
                    4'h4: prdata <= status_reg;
                    4'h8: prdata <= data0_reg;
                    4'hC: prdata <= data1_reg;
                    default: begin
                        prdata  <= 32'd0;
                        pslverr <= 1'b1; // Invalid read address
                    end
                endcase
            end
        end
    end
end
endmodule