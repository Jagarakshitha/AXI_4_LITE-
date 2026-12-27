module axi4_lite_write (
input         ACLK,
input         ARESETn,
//==================================================
// AXI Write Address Channel
//==================================================
input  [31:0] AWADDR,
input         AWVALID,
output        AWREADY,

//==================================================
// AXI Write Data Channel
//==================================================
input  [31:0] WDATA,
input  [3:0]  WSTRB,
input         WVALID,
output        WREADY,

//==================================================
// AXI Write Response Channel
//==================================================
output [1:0]  BRESP,
output        BVALID,
input         BREADY,

//==================================================
// Interface to REG_BANK
//==================================================
output        write_enable,
output [31:0] write_address,
output [31:0] write_data,
output [3:0]  write_strobe
);
  //==================================================
// Internal storage
//==================================================

reg [31:0] awaddr_reg;
reg [31:0] wdata_reg;
reg [3:0]  wstrb_reg;

reg aw_received;
reg w_received;

reg bvalid_reg;
reg [1:0] bresp_reg;


//==================================================
// AXI READY signals
//==================================================

assign AWREADY = !aw_received && !bvalid_reg;

assign WREADY  = !w_received && !bvalid_reg;


//==================================================
// AXI response outputs
//==================================================

assign BVALID = bvalid_reg;
assign BRESP  = bresp_reg;


//==================================================
// Interface to REG_BANK
//==================================================

assign write_enable = aw_received && w_received && !bvalid_reg;

assign write_address = awaddr_reg;
assign write_data    = wdata_reg;
assign write_strobe  = wstrb_reg;


//==================================================
// Sequential logic
//==================================================

always @(posedge ACLK or negedge ARESETn) begin

    if (!ARESETn) begin

        awaddr_reg <= 32'h00000000;
        wdata_reg  <= 32'h00000000;
        wstrb_reg  <= 4'b0000;

        aw_received <= 1'b0;
        w_received  <= 1'b0;

        bvalid_reg <= 1'b0;
        bresp_reg  <= 2'b00;

    end

    else begin

        //--------------------------------------------------
        // Capture Write Address
        //--------------------------------------------------

        if (AWVALID && AWREADY) begin

            awaddr_reg  <= AWADDR;
            aw_received <= 1'b1;

        end


        //--------------------------------------------------
        // Capture Write Data
        //--------------------------------------------------

        if (WVALID && WREADY) begin

            wdata_reg  <= WDATA;
            wstrb_reg  <= WSTRB;
            w_received <= 1'b1;

        end


        //--------------------------------------------------
        // Generate Write Response
        //--------------------------------------------------

        if (aw_received && w_received && !bvalid_reg) begin

            bvalid_reg <= 1'b1;

            // Default response = OKAY
            bresp_reg <= 2'b00;

        end


        //--------------------------------------------------
        // Complete Write Response
        //--------------------------------------------------

        if (bvalid_reg && BREADY) begin

            bvalid_reg <= 1'b0;

            aw_received <= 1'b0;
            w_received  <= 1'b0;

        end

    end

end
endmodule
