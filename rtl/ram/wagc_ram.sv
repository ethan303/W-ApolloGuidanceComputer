module wagc_ram #(
    parameter DATA_WIDTH = 16,
    parameter RAM_ADDR_WIDTH = 11,
    parameter TB_FILE = ""
)(
    input  logic clk,
    input  logic EMemWrite,
    input  logic [RAM_ADDR_WIDTH-1:0] addr,
    input  logic [DATA_WIDTH-1:0] wdata,
    output logic [DATA_WIDTH-1:0] rdata
);

// Note: this behavioral RAM model allows reads/writes in the same cycle
// with a single address bus

logic [DATA_WIDTH-1:0] erasable_mem [0:(1 << RAM_ADDR_WIDTH)-1];

initial begin // Synthesis won't include this?
    if(TB_FILE != "") begin
        $display("WAGC RAM: Testbench detected, loading test file...");
        $readmemh(TB_FILE, erasable_mem);
    end
end

always @ (posedge clk) begin
    if(EMemWrite) begin
        //$display("W-AGC -> Writing value 0x%H at RAM addr 0o%o", wdata, addr);
        erasable_mem[addr] <= wdata;
    end
    rdata <= erasable_mem[addr];

end




endmodule