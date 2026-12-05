`timescale 1ns/10ps
module wagc_top_tb;
    logic clk, rst;
    always #10 clk = ~clk;

    wagc_top #(
        .PROGRAM_FILE("rtl/top/mem/wagc_prog.hex"),
        .RAM_TEST_FILE("rtl/ram/tb/wagc_ram_top_tb.hex"),
        .TOP_ROM_ADDR_WIDTH(16),
        .TOP_RAM_ADDR_WIDTH(11),
        .TOP_DATA_WIDTH(16)
    ) ApolloGuidanceComputer (
        .clk,
        .rst
    );

    typedef enum logic [1:0] {
        FETCH     = 2'b00,
        DECODE    = 2'b01,
        EXECUTE   = 2'b10,
        WRITEBACK = 2'b11
    } multicycle_state_t;

    // typedef struct {
    //     logic 
    // } ins_tv_t;

    task automatic wait_ins_done();
        do // Make sure we're not already in FETCH
            @(posedge clk);
        while(ApolloGuidanceComputer.ctrl_unit.c_wagc_state == FETCH);

        do // With dowhile, we should be able to skip the case of initial fetch state
            @(posedge clk);
        while(ApolloGuidanceComputer.ctrl_unit.c_wagc_state != FETCH);
    endtask

    logic [15:0] A, Q;
    assign A = ApolloGuidanceComputer.reg_file.registers[0];
    assign Q = ApolloGuidanceComputer.reg_file.registers[2];
    int status = 1;
    initial begin
        

        clk = 1'b0;
        rst = 1'b0; #2; rst = 1'b1; // Async reset

        $display("******************************************************");
        $display("************* WAGC Instruction Test Suite ************");
        $display("******************************************************");
        // AD 0100 - RAM @0o0100 as 12 (0xC)
        wait_ins_done();
        $display("**** WAGC_TOP_TB: AD_K DONE");
        assert( // Reg A should be 0xC
            A == 16'hC
        ) begin
            $display("****    AD_K PASS");
        end else $error("**** WAGC_TOP_TB: AD_K FAIL, expected=0x%H, observed=0x%H", 16'hC, A);

        // MASK 0101 - RAM @0o0101 as 7 (0x7)
        wait_ins_done();
        $display("**** WAGC_TOP_TB: MASK_K DONE");
        assert(
            A == 16'h4
        ) begin
            $display("****    MASK_K PASS");
        end else $error("**** WAGC_TOP_TB: MASK_K FAIL, expected=0x%H, observed=0x%H", 16'h4, A);

        // INCR 0102 - RAM @0o0102 as 5 (0x5)
        wait_ins_done();
        $display("**** WAGC_TOP_TB: INCR_E DONE");
        assert(
            ApolloGuidanceComputer.erasable_mem.erasable_mem[11'h42] == 16'h6
        ) begin
            $display("****    INCR_E PASS");
        end else $error("**** INCR_E FAIL, expected=0x%H, observed=0x%H", 16'h6, ApolloGuidanceComputer.erasable_mem.erasable_mem[11'h42]);

        // ADS 0102 - RAM @0o0103 as 0xC04
        wait_ins_done();
        
        $display("**** WAGC_TOP_TB: ADS_E DONE");
        assert(
            ApolloGuidanceComputer.erasable_mem.erasable_mem[11'h43] == 16'hC08
        ) begin
            status = 0;
        end else $error("**** ADS_E FAIL, (RAM) expected=0x%H, observed=0x%H", 16'hC08, ApolloGuidanceComputer.erasable_mem.erasable_mem[11'h43]);

        assert(
            A == 16'hC08
        ) begin
            status = 0;
        end else $error("**** ADS_E FAIL, (A REG) expected=0x%H, observed=0x%H", 16'hC08, A);
        if(status == 0)
            $display("****    ADS_E PASS");

        $display("******************************************************");

        $finish;
    end

endmodule