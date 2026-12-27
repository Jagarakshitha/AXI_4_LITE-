interface axi_interface (
    input logic ACLK,
    input logic ARESETn
);

    // --------------------------------
    // Write Address Channel
    // --------------------------------
    logic [31:0] AWADDR;
    logic [2:0]  AWPROT;
    logic        AWVALID;
    logic        AWREADY;

    // --------------------------------
    // Write Data Channel
    // --------------------------------
    logic [31:0] WDATA;
    logic [3:0]  WSTRB;
    logic        WVALID;
    logic        WREADY;

    // --------------------------------
    // Write Response Channel
    // --------------------------------
    logic [1:0] BRESP;
    logic       BVALID;
    logic       BREADY;

    // --------------------------------
    // Read Address Channel
    // --------------------------------
    logic [31:0] ARADDR;
    logic [2:0]  ARPROT;
    logic        ARVALID;
    logic        ARREADY;

    // --------------------------------
    // Read Data Channel
    // --------------------------------
    logic [31:0] RDATA;
    logic [1:0]  RRESP;
    logic        RVALID;
    logic        RREADY;


    // =================================
    // MASTER CLOCKING BLOCK
    // =================================
    clocking master_cb @(posedge ACLK);

        default input #1step output #1step;

        // Write Address
        output AWADDR, AWPROT, AWVALID;
        input  AWREADY;

        // Write Data
        output WDATA, WSTRB, WVALID;
        input  WREADY;

        // Write Response
        input  BRESP, BVALID;
        output BREADY;

        // Read Address
        output ARADDR, ARPROT, ARVALID;
        input  ARREADY;

        // Read Data
        input  RDATA, RRESP, RVALID;
        output RREADY;

    endclocking


    // =================================
    // MONITOR CLOCKING BLOCK
    // =================================
    clocking monitor_cb @(posedge ACLK);

        default input #1step;

        input AWADDR, AWPROT, AWVALID, AWREADY;
        input WDATA, WSTRB, WVALID, WREADY;
        input BRESP, BVALID, BREADY;
        input ARADDR, ARPROT, ARVALID, ARREADY;
        input RDATA, RRESP, RVALID, RREADY;

    endclocking


    // =================================
    // MODPORTS
    // =================================

    modport MASTER (
        input ACLK, ARESETn,
        clocking master_cb
    );

    modport SLAVE (
        input ACLK, ARESETn,
        input AWADDR, AWPROT, AWVALID,
        output AWREADY,
        input WDATA, WSTRB, WVALID,
        output WREADY,
        output BRESP, BVALID,
        input BREADY,
        input ARADDR, ARPROT, ARVALID,
        output ARREADY,
        output RDATA, RRESP, RVALID,
        input RREADY
    );

    modport MONITOR (
        input ACLK, ARESETn,
        clocking monitor_cb
    );

endinterface
