module reg_bank (
input         ACLK,
input         ARESETn,

```
// Write interface
input         write_enable,
input  [31:0] write_address,
input  [31:0] write_data,
input  [3:0]  write_strobe,

// Read interface
input  [31:0] read_address,
output reg [31:0] read_data
```

);

```
// --------------------------------------------------
// Register storage
// --------------------------------------------------

reg [31:0] ctrl_reg;
reg [31:0] status_reg;
reg [31:0] data_reg;
reg [31:0] config_reg;

// --------------------------------------------------
// WRITE LOGIC
// --------------------------------------------------

always @(posedge ACLK or negedge ARESETn) begin

    if (!ARESETn) begin

        ctrl_reg   <= 32'h00000000;
        status_reg <= 32'h00000000;
        data_reg   <= 32'h00000000;
        config_reg <= 32'h00000000;

    end

    else begin

        if (write_enable) begin

            case (write_address)

                // CTRL : 0x0000
                32'h00000000: begin

                    if (write_strobe[0])
                        ctrl_reg[7:0] <= write_data[7:0];

                    if (write_strobe[1])
                        ctrl_reg[15:8] <= write_data[15:8];

                    if (write_strobe[2])
                        ctrl_reg[23:16] <= write_data[23:16];

                    if (write_strobe[3])
                        ctrl_reg[31:24] <= write_data[31:24];

                end

                // STATUS : 0x0004
                // Read-only, so ignore writes
                32'h00000004: begin

                end

                // DATA : 0x0008
                32'h00000008: begin

                    if (write_strobe[0])
                        data_reg[7:0] <= write_data[7:0];

                    if (write_strobe[1])
                        data_reg[15:8] <= write_data[15:8];

                    if (write_strobe[2])
                        data_reg[23:16] <= write_data[23:16];

                    if (write_strobe[3])
                        data_reg[31:24] <= write_data[31:24];

                end

                // CONFIG : 0x000C
                32'h0000000C: begin

                    if (write_strobe[0])
                        config_reg[7:0] <= write_data[7:0];

                    if (write_strobe[1])
                        config_reg[15:8] <= write_data[15:8];

                    if (write_strobe[2])
                        config_reg[23:16] <= write_data[23:16];

                    if (write_strobe[3])
                        config_reg[31:24] <= write_data[31:24];

                end

                // Invalid address
                default: begin

                    // Do nothing

                end

            endcase

        end
    end
end

// --------------------------------------------------
// READ LOGIC
// --------------------------------------------------

always @(*) begin

    case (read_address)

        32'h00000000:
            read_data = ctrl_reg;

        32'h00000004:
            read_data = status_reg;

        32'h00000008:
            read_data = data_reg;

        32'h0000000C:
            read_data = config_reg;

        // Invalid address
        default:
            read_data = 32'h00000000;

    endcase

end
```

endmodule
