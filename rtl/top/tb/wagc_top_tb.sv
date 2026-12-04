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


    initial begin
        

        clk = 1'b0;
        rst = 1'b0; #2; rst = 1'b1; // Async reset

        /*
            Running ROM program
            @0800
            6040 -> AD K at 0040   (check wagc_ram_top_tb.hex)
            7041 -> MASK K at 0041 (check wagc_ram_top_tb.hex)

            With RAM preloaded:
            @0040
            0003
            0009
            0010
        */

        repeat(16*4) @(posedge clk); #1;

        


        $finish;
    end

endmodule