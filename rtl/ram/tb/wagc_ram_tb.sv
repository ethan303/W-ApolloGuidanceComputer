`timescale 1ns/10ps
module wagc_ram_tb;
    logic clk, EMemWrite;
    const int ADDR_WIDTH = 11;
    const int DATA_WIDTH = 16;
    logic [10:0] addr;
    logic [15:0] wdata;
    logic [15:0] rdata;

    wagc_ram #(
        .DATA_WIDTH (16),
        .ADDR_WIDTH (11),
        .TB_FILE    ("rtl/ram/tb/wagc_ram_tb_f.hex")
    ) ram_dut (
        .clk,
        .EMemWrite,
        .addr,
        .wdata,
        .rdata
    );

    typedef struct {
        logic EMemWrite_test;
        logic [10:0] addr_test;
        logic [15:0] wdata_test;
        logic [15:0] rdata_test;
    } ram_tv_t;

    ram_tv_t ram_tvs[0:2] = '{
        '{1'o0, 11'o0000, 16'o000000, 16'hDEAD},  // Basic read
        '{1'o1, 11'o0001, 16'o123456, 16'hBEEF},  // Basic write (with read value check)
        '{1'o0, 11'o0001, 16'o000000, 16'o123456} // Check read after write
    };

    always #10 clk = ~clk;
    integer pflag = 0;
    integer oflag = 0;
    initial begin
        clk = 1'b0; // init clock low
        
        foreach (ram_tvs[i]) begin
            EMemWrite = ram_tvs[i].EMemWrite_test;
            addr      = ram_tvs[i].addr_test;
            wdata     = ram_tvs[i].wdata_test;
            pflag     = 0;

            @(posedge clk); #1;

            // Check results

            assert(rdata == ram_tvs[i].rdata_test)
            else begin
                pflag = 1;
                $display("RAM_TV %d FAIL, expected rdata=%o, observed rdata=%o", i, ram_tvs[i].rdata_test, rdata);
            end
            if(pflag == 0) $display("RAM_TV #%d PASS", i);
            else begin
                oflag = 1;
                $display("RAM_TV #%d FAIL", i);
            end
        end
        assert(oflag == 0) $display ("RAM_TV ALL TESTS PASS"); else $fatal("One or more RAM_TV FAIL");
        $finish;
        
    end

endmodule