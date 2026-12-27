module axi4_lite_slave (
    input         ACLK,
    input         ARESETn,

    //========================================================
    // WRITE ADDRESS CHANNEL
    //========================================================
    input  [31:0]  AWADDR,
    input  [2:0]   AWPROT,
    input         AWVALID,
    output        AWREADY,

    //========================================================
    // WRITE DATA CHANNEL
    //========================================================
    input  [31:0]  WDATA,
    input  [3:0]   WSTRB,
    input         WVALID,
    output        WREADY,

    //========================================================
    // WRITE RESPONSE CHANNEL
    //========================================================
    output [1:0]   BRESP,
    output        BVALID,
    input         BREADY,

    //========================================================
    // READ ADDRESS CHANNEL
    //========================================================
    input  [31:0]  ARADDR,
    input  [2:0]   ARPROT,
    input         ARVALID,
    output        ARREADY,

    //========================================================
    // READ DATA CHANNEL
    //========================================================
    output [31:0]  RDATA,
    output [1:0]   RRESP,
    output        RVALID,
    input         RREADY
);


    //========================================================
    // INTERNAL WRITE SIGNALS
    //========================================================

    wire        write_enable;
    wire [31:0] write_address;
    wire [31:0] write_data;
    wire [3:0]  write_strobe;


    //========================================================
    // INTERNAL READ SIGNALS
    //========================================================

    wire [31:0] read_address;
    wire [31:0] read_data;


    //========================================================
    // WRITE CHANNEL
    //========================================================

    axi4_lite_write u_axi4_lite_write (

        .ACLK          (ACLK),
        .ARESETn       (ARESETn),

        .AWADDR        (AWADDR),
        .AWVALID       (AWVALID),
        .AWREADY       (AWREADY),

        .WDATA         (WDATA),
        .WSTRB         (WSTRB),
        .WVALID        (WVALID),
        .WREADY        (WREADY),

        .BRESP         (BRESP),
        .BVALID        (BVALID),
        .BREADY        (BREADY),

        .write_enable  (write_enable),
        .write_address (write_address),
        .write_data    (write_data),
        .write_strobe  (write_strobe)
    );


    //========================================================
    // READ CHANNEL
    //========================================================

    axi4_lite_read u_axi4_lite_read (

        .ACLK          (ACLK),
        .ARESETn       (ARESETn),

        .ARADDR        (ARADDR),
        .ARVALID       (ARVALID),
        .ARREADY       (ARREADY),

        .RDATA         (RDATA),
        .RRESP         (RRESP),
        .RVALID        (RVALID),
        .RREADY        (RREADY),

        .read_address  (read_address),
        .read_data     (read_data)
    );


    //========================================================
    // REGISTER BANK
    //========================================================

    reg_bank u_reg_bank (

        .ACLK          (ACLK),
        .ARESETn       (ARESETn),

        .write_enable  (write_enable),
        .write_address (write_address),
        .write_data    (write_data),
        .write_strobe  (write_strobe),

        .read_address  (read_address),
        .read_data     (read_data)
    );


endmodule
