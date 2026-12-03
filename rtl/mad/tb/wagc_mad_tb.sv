`timescale 1ns/10ps
module wagc_mad_tb;
    logic [11:0] InputAddr, BB, RegAddr;
    logic FEXT, WriteIncoming, Fetch, EMemWrite, RegWrite;
    logic [15:0] FMemAddr;
    logic [10:0] EMemAddr;

    typedef struct {
        // Inputs
        logic [11:0] InputAddr_test;
        logic [11:0] BB_test;
        logic FEXT_test;
        logic WriteIncoming_test;
        logic Fetch_test;

        // Expected Outputs
        logic EMemWrite_test;
        logic RegWrite_test;
        logic [15:0] FMemAddr_test;
        logic [10:0] EMemAddr_test;
        logic [11:0] RegAddr_test;
    } mad_tv_t;

    mad_tv_t mad_tvs[0:7] = '{
        // ------ Register addr ------ 
        '{12'o0004, 12'oxxxx, 1'o0, 1'o0, 1'o0, // Regular RegAddr
/*OUT->*/ 1'o0, 1'o0, 16'o000000, 11'o0000, 12'o0004}, 

        '{12'o0050, 12'oxxxx, 1'o0, 1'o1, 1'o0, // RegAddr w/ write
/*OUT->*/ 1'o0, 1'o1, 16'o000000, 11'o0000, 12'o0050}, 
        
        // ------ RAM Addr ------ 
        '{12'o1257, 12'oxxxx, 1'o0, 1'o0, 1'o0, // Non-switchable RAM
/*OUT->*/ 1'o0, 1'o0, 16'o000000, 11'o1257, 12'o0000},

        '{12'o1500, 12'o0005, 1'o0, 1'o1, 1'o0, // Switchable RAM, 5th bank, w/ write
/*OUT->*/ 1'o1, 1'o0, 16'o000000, 11'o2500, 12'o0000},

        '{12'o1776, 12'o0007, 1'o1, 1'o1, 1'o0, // Switchable HIGH RAM w/ write
/*OUT->*/ 1'o1, 1'o0, 16'o000000, 11'o3776, 12'o0000},

        // ------ ROM Addr ------ 
        '{12'o2001, 12'o1600, 1'o1, 1'o0, 1'o0, // Switched ROM, 7th bank, FEXT HIGH (no effect, FB[4:3] != 2'b11)
/*OUT->*/ 1'o0, 1'o0, 16'o016001, 11'o0000, 12'o0000}, 

        '{12'o6003, 12'o1001, 1'o1, 1'o0, 1'o0, // Fixed-Fixed ROM, FEXT HIGH with BB val (no effect)
/*OUT->*/ 1'o0, 1'o0, 16'o006003, 11'o0000, 12'o0000},

        '{12'o3700, 12'o7600, 1'o1, 1'o0, 1'o0, // Switched ROM, 
/*OUT->*/ 1'o0, 1'o0, 16'o117700, 11'o0000, 12'o0000}
    };

    // Another note: NASA did not wire FMem blocks for FMem banks > 43 (octal), or (100_011)
    // might want to handle that when we start running Apollo flight software on the machine

    wagc_mad mad_dut (
        .InputAddr,
        .BB,
        .FEXT,
        .WriteIncoming,
        .Fetch,
        .RegAddr,
        .FMemAddr,
        .EMemAddr,
        .EMemWrite,
        .RegWrite
    );
    integer pflag = 0;
    integer oflag = 0;
    initial begin
        foreach (mad_tvs[i]) begin
            pflag = 0;
            InputAddr     = mad_tvs[i].InputAddr_test;
            BB            = mad_tvs[i].BB_test;
            FEXT          = mad_tvs[i].FEXT_test;
            WriteIncoming = mad_tvs[i].WriteIncoming_test;
            Fetch         = mad_tvs[i].Fetch_test;

            #5; // Let comb settle
        
            assert(EMemWrite == mad_tvs[i].EMemWrite_test)
            else begin
                pflag = 1;
                $display("MAD_TV %d FAIL, expected EMemWrite=%o, observed EMemWrite=%o", i, mad_tvs[i].EMemWrite_test, EMemWrite);
            end
            
            assert(RegWrite == mad_tvs[i].RegWrite_test)
            else begin
                pflag = 1;
                $display("MAD_TV %d FAIL, expected RegWrite=%o, observed RegWrite=%o", 
                        i, mad_tvs[i].RegWrite_test, RegWrite);
            end

            assert(FMemAddr == mad_tvs[i].FMemAddr_test)
            else begin
                pflag = 1;
                $display("MAD_TV %d FAIL, expected FMemAddr=%o, observed FMemAddr=%o", 
                        i, mad_tvs[i].FMemAddr_test, FMemAddr);
            end

            assert(EMemAddr == mad_tvs[i].EMemAddr_test)
            else begin
                pflag = 1;
                $display("MAD_TV %d FAIL, expected EMemAddr=%o, observed EMemAddr=%o", 
                        i, mad_tvs[i].EMemAddr_test, EMemAddr);
            end

            assert(RegAddr == mad_tvs[i].RegAddr_test)
            else begin
                pflag = 1;
                $display("MAD_TV %d FAIL, expected RegAddr=%o, observed RegAddr=%o", 
                        i, mad_tvs[i].RegAddr_test, RegAddr);
            end
            if(pflag == 0) $display("MAD_TV #%d PASS", i);
            else begin
                $display("MAD_TV #%d FAIL", i);
            end
        end
        assert(oflag == 0) $display("MAD_TV ALL TESTS PASS"); else $fatal("One or more MAD_TV FAIL");
    end


endmodule