module wagc_rom #(
    parameter PROGRAM_FILE = "",
    parameter DATA_WIDTH = 16,
    parameter ROM_ADDR_WIDTH = 16  // Note, the original AGC used banking using an FB register, 
)(
    input logic clk,
    input logic [15:0] raddr,
    output logic [15:0] rdata
);
    // Holds all 36K words
    logic [DATA_WIDTH-1:0] core_rope_mem [0:(1 << ROM_ADDR_WIDTH)-1];
    initial begin
        if(PROGRAM_FILE != "") begin
            $display("WAGC ROM: Testbench detected, loading test program...");
            $readmemh(PROGRAM_FILE, core_rope_mem);
        end
    end
   
    // Async memory, easier for this implementation
    assign rdata = core_rope_mem[raddr];
    

endmodule