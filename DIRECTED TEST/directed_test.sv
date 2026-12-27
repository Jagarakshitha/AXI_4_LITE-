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
`uvm_info("WRITE_REQUEST",
  $sformatf("WRITE REQUEST: Address=0x%08h, Data=0x%08h, WSTRB=%04b, AWPROT=%03b",
            req.awaddr, req.wdata, req.wstrb, req.awprot),
  UVM_LOW)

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

    `uvm_info("READ_REQUEST",
  $sformatf("READ REQUEST: Address=0x%08h, ARPROT=%03b",
            req.araddr, req.arprot),
  UVM_LOW)
    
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

    


////////////////////////////////////////////////////////
// DIRECTED TEST 1: READ AFTER WRITE
////////////////////////////////////////////////////////

class test_read_after_write extends uvm_sequence;

  `uvm_object_utils(test_read_after_write)
  `uvm_declare_p_sequencer(axi_virtual_sequencer)

  function new(string name = "test_read_after_write");
    super.new(name);
  endfunction

  task body();

    axi_write_item wr;
    axi_read_item rd;

    wr = axi_write_item::type_id::create("wr");

    start_item(wr, -1, p_sequencer.write_seqr);

    wr.awaddr = 32'h08;
    wr.awprot = 0;
    wr.wdata  = 32'hA6012A97;
    wr.wstrb  = 4'b1111;

    finish_item(wr);

    if (wr.bresp != 2'b00)
      `uvm_error("TEST1", "Write response was not OKAY")

    rd = axi_read_item::type_id::create("rd");

    start_item(rd, -1, p_sequencer.read_seqr);

    rd.araddr = 32'h08;
    rd.arprot = 0;

    finish_item(rd);

    if (rd.rdata == 32'hA6012A97 && rd.rresp == 2'b00)
      `uvm_info("TEST1", "PASS: Read after write", UVM_LOW)
    else
      `uvm_error("TEST1",
        $sformatf("FAIL: Expected=A6012A97 Actual=%0h", rd.rdata))

  endtask

endclass


////////////////////////////////////////////////////////
// DIRECTED TEST 2: ALL WRITABLE REGISTERS
////////////////////////////////////////////////////////

class test_writable_registers extends uvm_sequence;

  `uvm_object_utils(test_writable_registers)
  `uvm_declare_p_sequencer(axi_virtual_sequencer)

  function new(string name = "test_writable_registers");
    super.new(name);
  endfunction

  task body();

    axi_write_item wr;
    axi_read_item rd;

    bit [31:0] addresses[3] = '{32'h00, 32'h08, 32'h0C};
    bit [31:0] values[3] = '{32'h12345678, 32'hABCDEF12, 32'h87654321};

    for (int i = 0; i < 3; i++) begin

      wr = axi_write_item::type_id::create("wr");

      start_item(wr, -1, p_sequencer.write_seqr);

      wr.awaddr = addresses[i];
      wr.awprot = 0;
      wr.wdata  = values[i];
      wr.wstrb  = 4'b1111;

      finish_item(wr);

      rd = axi_read_item::type_id::create("rd");

      start_item(rd, -1, p_sequencer.read_seqr);

      rd.araddr = addresses[i];
      rd.arprot = 0;

      finish_item(rd);

      if (rd.rdata == values[i] && rd.rresp == 2'b00)
        `uvm_info("TEST2",
          $sformatf("PASS: Address=%0h Data=%0h",
                    addresses[i], rd.rdata), UVM_LOW)
      else
        `uvm_error("TEST2",
          $sformatf("FAIL: Address=%0h Expected=%0h Actual=%0h",
                    addresses[i], values[i], rd.rdata))

    end

  endtask

endclass


////////////////////////////////////////////////////////
// DIRECTED TEST 3: STATUS REGISTER IS READ ONLY
////////////////////////////////////////////////////////

class test_status_register extends uvm_sequence;

  `uvm_object_utils(test_status_register)
  `uvm_declare_p_sequencer(axi_virtual_sequencer)

  function new(string name = "test_status_register");
    super.new(name);
  endfunction

  task body();

    axi_write_item wr;
    axi_read_item rd;

    // Read initial STATUS value
    rd = axi_read_item::type_id::create("rd_before");

    start_item(rd, -1, p_sequencer.read_seqr);
    rd.araddr = 32'h04;
    rd.arprot = 0;
    finish_item(rd);

    // Attempt to write STATUS
    wr = axi_write_item::type_id::create("wr");

    start_item(wr, -1, p_sequencer.write_seqr);
    wr.awaddr = 32'h04;
    wr.awprot = 0;
    wr.wdata  = 32'hDEADBEEF;
    wr.wstrb  = 4'b1111;
    finish_item(wr);

    // Read STATUS again
    rd = axi_read_item::type_id::create("rd_after");

    start_item(rd, -1, p_sequencer.read_seqr);
    rd.araddr = 32'h04;
    rd.arprot = 0;
    finish_item(rd);

    if (rd.rdata == 32'h00000000 && wr.bresp == 2'b00)
      `uvm_info("TEST3", "PASS: STATUS write ignored", UVM_LOW)
    else
      `uvm_error("TEST3",
        $sformatf("FAIL: STATUS=%0h BRESP=%0b",
                  rd.rdata, wr.bresp))

  endtask

endclass


////////////////////////////////////////////////////////
// DIRECTED TEST 4: INVALID ADDRESS ACCESS
////////////////////////////////////////////////////////

class test_invalid_address extends uvm_sequence;

  `uvm_object_utils(test_invalid_address)
  `uvm_declare_p_sequencer(axi_virtual_sequencer)

  function new(string name = "test_invalid_address");
    super.new(name);
  endfunction

  task body();

    axi_write_item wr;
    axi_read_item rd;

    // Invalid write
    wr = axi_write_item::type_id::create("wr");

    start_item(wr, -1, p_sequencer.write_seqr);

    wr.awaddr = 32'h10;
    wr.awprot = 0;
    wr.wdata  = 32'hDEADBEEF;
    wr.wstrb  = 4'b1111;

    finish_item(wr);

    // Invalid read
    rd = axi_read_item::type_id::create("rd");

    start_item(rd, -1, p_sequencer.read_seqr);

    rd.araddr = 32'h10;
    rd.arprot = 0;

    finish_item(rd);

    if (wr.bresp == 2'b00 &&
        rd.rdata == 32'h00000000 &&
        rd.rresp == 2'b00)

      `uvm_info("TEST4", "PASS: Invalid address handling", UVM_LOW)

    else
      `uvm_error("TEST4",
        $sformatf("FAIL: BRESP=%0b RDATA=%0h RRESP=%0b",
                  wr.bresp, rd.rdata, rd.rresp))

  endtask

endclass


////////////////////////////////////////////////////////
// DIRECTED TEST 5: PARTIAL WRITE USING WSTRB
////////////////////////////////////////////////////////

class test_partial_write extends uvm_sequence;

  `uvm_object_utils(test_partial_write)
  `uvm_declare_p_sequencer(axi_virtual_sequencer)

  function new(string name = "test_partial_write");
    super.new(name);
  endfunction

  task body();

    axi_write_item wr;
    axi_read_item rd;

    // Initial full write
    wr = axi_write_item::type_id::create("wr_initial");

    start_item(wr, -1, p_sequencer.write_seqr);
    wr.awaddr = 32'h08;
    wr.awprot = 0;
    wr.wdata  = 32'h11223344;
    wr.wstrb  = 4'b1111;
    finish_item(wr);

    // Update byte 0 and byte 2 only
    wr = axi_write_item::type_id::create("wr_partial");

    start_item(wr, -1, p_sequencer.write_seqr);
    wr.awaddr = 32'h08;
    wr.awprot = 0;
    wr.wdata  = 32'hAABBCCDD;
    wr.wstrb  = 4'b0101;
    finish_item(wr);

    // Read back
    rd = axi_read_item::type_id::create("rd");

    start_item(rd, -1, p_sequencer.read_seqr);
    rd.araddr = 32'h08;
    rd.arprot = 0;
    finish_item(rd);

    // Expected: 11BB33DD
    if (rd.rdata == 32'h11BB33DD)
      `uvm_info("TEST5", "PASS: Partial write", UVM_LOW)
    else
      `uvm_error("TEST5",
        $sformatf("FAIL: Expected=11BB33DD Actual=%0h",
                  rd.rdata))

  endtask

endclass


////////////////////////////////////////////////////////
// DIRECTED TEST 6: BACK-TO-BACK TRANSACTIONS
////////////////////////////////////////////////////////

class test_back_to_back extends uvm_sequence;

  `uvm_object_utils(test_back_to_back)
  `uvm_declare_p_sequencer(axi_virtual_sequencer)

  function new(string name = "test_back_to_back");
    super.new(name);
  endfunction

  task body();

    axi_write_item wr;
    axi_read_item rd;

    for (int i = 0; i < 3; i++) begin

      wr = axi_write_item::type_id::create("wr");

      start_item(wr, -1, p_sequencer.write_seqr);

      wr.awaddr = 32'h08;
      wr.awprot = 0;
      wr.wdata  = 32'h10000000 + i;
      wr.wstrb  = 4'b1111;

      finish_item(wr);

      rd = axi_read_item::type_id::create("rd");

      start_item(rd, -1, p_sequencer.read_seqr);

      rd.araddr = 32'h08;
      rd.arprot = 0;

      finish_item(rd);

      if (rd.rdata == (32'h10000000 + i))
        `uvm_info("TEST6",
          $sformatf("PASS: Transaction %0d", i+1), UVM_LOW)
      else
        `uvm_error("TEST6",
          $sformatf("FAIL: Transaction %0d", i+1))

    end

  endtask

endclass
 
        
        
////////////////////////////////////////////////////////
// MAIN DIRECTED TEST SUITE
////////////////////////////////////////////////////////

class axi_directed_test_suite extends uvm_sequence;

  `uvm_object_utils(axi_directed_test_suite)
  `uvm_declare_p_sequencer(axi_virtual_sequencer)

  function new(string name = "axi_directed_test_suite");
    super.new(name);
  endfunction

  task body();

    test_read_after_write test1;
    test_writable_registers test2;
    test_status_register test3;
    test_invalid_address test4;
    test_partial_write test5;
    test_back_to_back test6;

    `uvm_info("TEST_SUITE",
      "========== AXI4-LITE VERIFICATION START ==========",
      UVM_NONE)

    // TEST 1
    `uvm_info("TEST_SUITE", "TEST 1: READ AFTER WRITE", UVM_NONE)
    test1 = test_read_after_write::type_id::create("test1");
    test1.start(p_sequencer);
    
    // TEST 2
    `uvm_info("TEST_SUITE", "TEST 2: WRITABLE REGISTERS", UVM_NONE)
    test2 = test_writable_registers::type_id::create("test2");
    test2.start(p_sequencer);

    // TEST 3
    `uvm_info("TEST_SUITE", "TEST 3: STATUS REGISTER", UVM_NONE)
    test3 = test_status_register::type_id::create("test3");
    test3.start(p_sequencer);

    // TEST 4
    `uvm_info("TEST_SUITE", "TEST 4: INVALID ADDRESS", UVM_NONE)
    test4 = test_invalid_address::type_id::create("test4");
    test4.start(p_sequencer);

    // TEST 5
    `uvm_info("TEST_SUITE", "TEST 5: PARTIAL WRITE", UVM_NONE)
    test5 = test_partial_write::type_id::create("test5");
    test5.start(p_sequencer);

    // TEST 6
    `uvm_info("TEST_SUITE", "TEST 6: BACK-TO-BACK TRANSACTIONS", UVM_NONE)
    test6 = test_back_to_back::type_id::create("test6");
    test6.start(p_sequencer);

    `uvm_info("TEST_SUITE",
      "========== AXI4-LITE VERIFICATION COMPLETE ==========",
      UVM_NONE)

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
  axi_directed_test_suite test_suite;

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

test_suite =
      axi_directed_test_suite::type_id::create("test_suite");

    test_suite.start(env.vseqr);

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
