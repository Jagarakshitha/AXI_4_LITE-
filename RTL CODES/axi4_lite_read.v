module axi4_lite_read (
input         ACLK,
input         ARESETn,

//==================================================
// AXI Read Address Channel
//==================================================
input  [31:0] ARADDR,
input         ARVALID,
output        ARREADY,

//==================================================
// AXI Read Data Channel
//==================================================
output [31:0] RDATA,
output [1:0]  RRESP,
output        RVALID,
input         RREADY,

//==================================================
// Interface to REG_BANK
//==================================================
output [31:0] read_address,
input  [31:0] read_data

);

//==================================================
// State declaration
//==================================================

reg [1:0] state;

parameter IDLE     = 2'b00;
parameter READ     = 2'b01;
parameter RESPONSE = 2'b10;

//==================================================
// Internal registers
//==================================================

reg [31:0] araddr_reg;

reg [31:0] rdata_reg;
reg [1:0]  rresp_reg;
reg        rvalid_reg;

//==================================================
// AXI outputs
//==================================================

assign ARREADY = (state == IDLE);

assign RVALID = rvalid_reg;
assign RDATA  = rdata_reg;
assign RRESP  = rresp_reg;

//==================================================
// Connection to REG_BANK
//==================================================

assign read_address = araddr_reg;

//==================================================
// Sequential logic
//==================================================

always @(posedge ACLK or negedge ARESETn) begin

    if (!ARESETn) begin

        state      <= IDLE;

        araddr_reg <= 32'h00000000;

        rdata_reg  <= 32'h00000000;
        rresp_reg  <= 2'b00;
        rvalid_reg <= 1'b0;

    end

    else begin

        case (state)

            //==================================================
            // IDLE
            //==================================================

            IDLE: begin

                rvalid_reg <= 1'b0;

                if (ARVALID && ARREADY) begin

                    // Capture the requested address
                    araddr_reg <= ARADDR;

                    // Move to READ state
                    state <= READ;

                end

            end

            //==================================================
            // READ
            //==================================================

            READ: begin

                // read_address is now araddr_reg.
                // REG_BANK has decoded this address and
                // produced the corresponding read_data.

                rdata_reg <= read_data;

                // Default response = OKAY
                rresp_reg <= 2'b00;

                // Response is now valid
                rvalid_reg <= 1'b1;

                state <= RESPONSE;

            end

            //==================================================
            // RESPONSE
            //==================================================

            RESPONSE: begin

                // Keep RVALID/RDATA/RRESP stable until
                // the master accepts the response.

                if (RVALID && RREADY) begin

                    rvalid_reg <= 1'b0;

                    state <= IDLE;

                end

            end

            //==================================================
            // Default
            //==================================================

            default: begin

                state <= IDLE;
                rvalid_reg <= 1'b0;

            end

        endcase

    end

end
endmodule
