`include "axi_interface.sv"
`include "uvm_macros.svh"
import uvm_pkg::*;


//--------------------------------------------------
// 1. WRITE TRANSACTION
//--------------------------------------------------


class axi_write_item extends uvm_sequence_item;

  rand bit [31:0] awaddr;
  rand bit [2:0]  awprot;
  rand bit [31:0] wdata;
  rand bit [3:0]  wstrb;
  bit [1:0] bresp;

  `uvm_object_utils_begin(axi_write_item)
    `uvm_field_int(awaddr, UVM_ALL_ON)
    `uvm_field_int(awprot, UVM_ALL_ON)
    `uvm_field_int(wdata, UVM_ALL_ON)
    `uvm_field_int(wstrb, UVM_ALL_ON)
  `uvm_field_int(bresp, UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "axi_write_item");
    super.new(name);
  endfunction

  constraint valid_address {
    awaddr inside {32'h00, 32'h04, 32'h08, 32'h0C};
  }

  constraint valid_strobe {
    wstrb inside {[4'b0000:4'b1111]};
  }

endclass

//--------------------------------------------------
// 2. READ TRANSACTION
//--------------------------------------------------

class axi_read_item extends uvm_sequence_item;

  rand bit [31:0] araddr;
  rand bit [2:0]  arprot;
  bit [31:0] rdata;
  bit [1:0]  rresp;

  `uvm_object_utils_begin(axi_read_item)
    `uvm_field_int(araddr, UVM_ALL_ON)
    `uvm_field_int(arprot, UVM_ALL_ON)
  `uvm_field_int(rdata, UVM_ALL_ON)
`uvm_field_int(rresp, UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "axi_read_item");
    super.new(name);
  endfunction

  constraint valid_address {
    araddr inside {32'h00, 32'h04, 32'h08, 32'h0C};
  }

endclass

//--------------------------------------------------
// 3. WRITE SEQUENCER
//--------------------------------------------------

class axi_write_sequencer extends uvm_sequencer #(axi_write_item);

    `uvm_component_utils(axi_write_sequencer)

    function new(string name = "axi_write_sequencer",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass

//--------------------------------------------------
// 3. READ SEQUENCER
//--------------------------------------------------


class axi_read_sequencer extends uvm_sequencer #(axi_read_item);

    `uvm_component_utils(axi_read_sequencer)

    function new(string name = "axi_read_sequencer",
                 uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass


//--------------------------------------------------
// 4. WRITE DRIVER
//--------------------------------------------------

class axi_write_driver extends uvm_driver #(axi_write_item);

  `uvm_component_utils(axi_write_driver)

  axi_write_item req;
  
  virtual axi_interface.MASTER vif;

  function new(string name = "axi_write_driver",
               uvm_component parent = null);
    super.new(name, parent);
  endfunction
  
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(virtual axi_interface.MASTER)::get(
          this, "", "vif", vif))
      `uvm_fatal("NO_VIF", "Virtual interface not found")

    `uvm_info("VIF",
      $sformatf("Virtual interface successfully received by %s",
                get_full_name()),
      UVM_MEDIUM)

endfunction

  task run_phase(uvm_phase phase);

  // Wait until DUT reset is released
  wait (vif.ARESETn === 1'b1);

  @(vif.master_cb);

  // Initialize master outputs
  vif.master_cb.AWVALID <= 0;
  vif.master_cb.WVALID  <= 0;
  vif.master_cb.BREADY  <= 0;

  forever begin
    seq_item_port.get_next_item(req);

    // Keep your existing write transaction logic here

      fork
        // Write Address Channel

        begin 
          @(vif.master_cb);

        vif.master_cb.AWADDR  <= req.awaddr;
        vif.master_cb.AWPROT  <= req.awprot;
        vif.master_cb.AWVALID <= 1'b1;

        do begin
          @(vif.master_cb);
        end while (!vif.master_cb.AWREADY);

        vif.master_cb.AWVALID <= 1'b0;
      end

      // Write Data Channel
      begin
        @(vif.master_cb);

        vif.master_cb.WDATA  <= req.wdata;
        vif.master_cb.WSTRB  <= req.wstrb;
        vif.master_cb.WVALID <= 1'b1;

        do begin
          @(vif.master_cb);
        end while (!vif.master_cb.WREADY);

        vif.master_cb.WVALID <= 1'b0;
      end

    join

    // Write Response Channel
    vif.master_cb.BREADY <= 1'b1;

    do begin
      @(vif.master_cb);
    end while (!vif.master_cb.BVALID);

    `uvm_info("WRITE_DRV",
      $sformatf("Write response received: BRESP=%0b",
                vif.master_cb.BRESP),
      UVM_MEDIUM)
      
      req.bresp = vif.master_cb.BRESP;

`uvm_info("WRITE_DRV",
  $sformatf("BRESP=%0b", req.bresp),
  UVM_MEDIUM)

    vif.master_cb.BREADY <= 1'b0;

      seq_item_port.item_done();

    end

  endtask

endclass
    

//--------------------------------------------------
// 5. READ DRIVER 
//--------------------------------------------------

class axi_read_driver extends uvm_driver #(axi_read_item);

  `uvm_component_utils(axi_read_driver)

  axi_read_item req;
  
  virtual axi_interface.MASTER vif;

  function new(string name = "axi_read_driver",
               uvm_component parent = null);
    super.new(name, parent);
  endfunction
  
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(virtual axi_interface.MASTER)::get(
          this, "", "vif", vif))
      `uvm_fatal("NO_VIF", "Virtual interface not found")

    `uvm_info("VIF",
      $sformatf("Virtual interface successfully received by %s",
                get_full_name()),
      UVM_MEDIUM)

endfunction

 task run_phase(uvm_phase phase);

  // Wait until DUT reset is released
  wait (vif.ARESETn === 1'b1);

  @(vif.master_cb);

  // Initialize master outputs
  vif.master_cb.ARVALID <= 0;
  vif.master_cb.RREADY  <= 0;

  forever begin
    seq_item_port.get_next_item(req);

    // Keep your existing read transaction logic here
      // Read Address Channel
    @(vif.master_cb);

    vif.master_cb.ARADDR  <= req.araddr;
    vif.master_cb.ARPROT  <= req.arprot;
    vif.master_cb.ARVALID <= 1'b1;

    do begin
      @(vif.master_cb);
    end while (!vif.master_cb.ARREADY);

    vif.master_cb.ARVALID <= 1'b0;

    // Read Data Channel
    vif.master_cb.RREADY <= 1'b1;

    do begin
      @(vif.master_cb);
    end while (!vif.master_cb.RVALID);
req.rdata = vif.master_cb.RDATA;
req.rresp = vif.master_cb.RRESP;

`uvm_info("READ_DRV",
  $sformatf("RDATA=%0h, RRESP=%0b",
            req.rdata, req.rresp),
  UVM_MEDIUM)

    vif.master_cb.RREADY <= 1'b0;

      seq_item_port.item_done();

    end

  endtask

endclass
    

//--------------------------------------------------
// 5. READ SEQUENCE 
//--------------------------------------------------

class axi_read_sequence extends uvm_sequence #(axi_read_item);

      `uvm_object_utils(axi_read_sequence)

      function new(string name = "axi_read_sequence");
    super.new(name);
  endfunction

  task body();

    axi_read_item rt;

    repeat (5) begin

      rt = axi_read_item::type_id::create("rt");

      start_item(rt);

      if (!rt.randomize())
        `uvm_fatal("RAND", "Read randomization failed")

      `uvm_info("READ_SEQ",
                $sformatf("READ transaction: ARADDR=%0h, ARPROT=%0h ",
                  rt.araddr, rt.arprot),
        UVM_MEDIUM)

        finish_item(rt);

    end

  endtask

endclass


//--------------------------------------------------
// 6. WRITE SEQUENCE 
//--------------------------------------------------

class axi_write_sequence extends uvm_sequence #(axi_write_item);

      `uvm_object_utils(axi_write_sequence)

      function new(string name = "axi_write_sequence");
    super.new(name);
  endfunction

  task body();

    axi_write_item wt;

    repeat (5) begin

      wt = axi_write_item::type_id::create("wt");

      start_item(wt);

      if (!wt.randomize())
        `uvm_fatal("RAND", "Write randomization failed")

      `uvm_info("WRITE_SEQ",
                $sformatf("WRITE Transaction: AWADDR=%0h, AWPROT=%0h, WDATA=%0h, WSTRB=%0b",
            wt.awaddr, wt.awprot, wt.wdata, wt.wstrb),
  UVM_MEDIUM)

        finish_item(wt);

    end

  endtask

endclass

//--------------------------------------------------
// 7. VIRTUAL SEQUENCER
//--------------------------------------------------

class axi_virtual_sequencer extends uvm_sequencer;

  `uvm_component_utils(axi_virtual_sequencer)

  axi_read_sequencer read_seqr;
  axi_write_sequencer write_seqr;

  function new(string name = "axi_virtual_sequencer",
               uvm_component parent = null);
    super.new(name, parent);
  endfunction

endclass

//--------------------------------------------------
// 8. VIRTUAL SEQUENCE
//--------------------------------------------------


class axi_virtual_sequence extends uvm_sequence;

  `uvm_object_utils(axi_virtual_sequence)
  `uvm_declare_p_sequencer(axi_virtual_sequencer)

  function new(string name = "axi_virtual_sequence");
    super.new(name);
  endfunction

  task body();

    axi_read_sequence  r_seq;
    axi_write_sequence w_seq;

    r_seq = axi_read_sequence::type_id::create("r_seq");
    w_seq = axi_write_sequence::type_id::create("w_seq");

    fork
      r_seq.start(p_sequencer.read_seqr);
      w_seq.start(p_sequencer.write_seqr);
    join

  endtask

endclass

//--------------------------------------------------
// 9. ENVIRONMENT
//--------------------------------------------------

class axi_env extends uvm_env;

  `uvm_component_utils(axi_env)

  axi_read_sequencer read_seqr;
  axi_write_sequencer write_seqr;

  axi_read_driver read_drv;
  axi_write_driver write_drv;

  axi_virtual_sequencer vseqr;

  function new(string name = "axi_env",
               uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    read_seqr  = axi_read_sequencer::type_id::create("read_seqr", this);
    write_seqr = axi_write_sequencer::type_id::create("write_seqr", this);

    read_drv  = axi_read_driver::type_id::create("read_drv", this);
    write_drv = axi_write_driver::type_id::create("write_drv", this);

    vseqr = axi_virtual_sequencer::type_id::create("vseqr", this);

  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    read_drv.seq_item_port.connect(read_seqr.seq_item_export);
    write_drv.seq_item_port.connect(write_seqr.seq_item_export);

    vseqr.read_seqr  = read_seqr;
    vseqr.write_seqr = write_seqr;

  endfunction

endclass


//--------------------------------------------------
// 10. TEST
//--------------------------------------------------

class axi_test extends uvm_test;

  `uvm_component_utils(axi_test)

  axi_env env;

  axi_virtual_sequence v_seq;

  function new(string name = "axi_test",
               uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);

    super.build_phase(phase);

    env = axi_env::type_id::create("env", this);

  endfunction

  task run_phase(uvm_phase phase);

  phase.raise_objection(this);

  v_seq = axi_virtual_sequence::type_id::create("v_seq");

  v_seq.start(env.vseqr);

  phase.drop_objection(this);

endtask

endclass


//--------------------------------------------------
// 11. TOP MODULE
//--------------------------------------------------



module tb_top;

    logic ACLK;
    logic ARESETn;

    // Interface instance
    axi_interface axi_if(ACLK, ARESETn);

    // Clock generation
    initial begin
        ACLK = 0;
        forever #5 ACLK = ~ACLK;
    end

    // Reset generation
    initial begin
        ARESETn = 0;
      repeat (5) @(posedge ACLK);
        @(negedge ACLK);
        ARESETn = 1;
    end

    // DUT instantiation
    axi4_lite_slave dut (
        .ACLK(axi_if.ACLK),
        .ARESETn(axi_if.ARESETn),

        .AWADDR(axi_if.AWADDR),
        .AWPROT(axi_if.AWPROT),
        .AWVALID(axi_if.AWVALID),
        .AWREADY(axi_if.AWREADY),

        .WDATA(axi_if.WDATA),
        .WSTRB(axi_if.WSTRB),
        .WVALID(axi_if.WVALID),
        .WREADY(axi_if.WREADY),

        .BRESP(axi_if.BRESP),
        .BVALID(axi_if.BVALID),
        .BREADY(axi_if.BREADY),

        .ARADDR(axi_if.ARADDR),
        .ARPROT(axi_if.ARPROT),
        .ARVALID(axi_if.ARVALID),
        .ARREADY(axi_if.ARREADY),

        .RDATA(axi_if.RDATA),
        .RRESP(axi_if.RRESP),
        .RVALID(axi_if.RVALID),
        .RREADY(axi_if.RREADY)
    );

    // UVM configuration
    initial begin

        uvm_config_db#(virtual axi_interface.MASTER)::set(
            null,
            "uvm_test_top.env.*",
            "vif",
            axi_if
        );

      run_test("axi_test");

    end

endmodule
