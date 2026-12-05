module wagc_reg_file(
    input  logic clk,
    input  logic rst,
    input  logic RegWrite,
    input  logic WriteA,
    input  logic WriteQ,
    input  logic [11:0] RegAddr, // 6 bits enough here... I think
    input  logic [15:0] wdata,
    output logic [15:0] BBReg,
    output logic [15:0] AReg,
    output logic [15:0] rdata
);
typedef enum logic [11:0] {
    A    = 12'o0000,
    L    = 12'o0001,
    Q    = 12'o0002,
    EB   = 12'o0003,
    FB   = 12'o0004,
    Z    = 12'o0005,
    BB   = 12'o0006,
    ZERO = 12'o0007

} register_map_t;

reg [15:0] registers [0:60];

assign BBReg = registers[BB];
assign AReg  = registers[A];

integer ii;
always_ff @(posedge clk, negedge rst) begin // Writes, Async active-low reset
    if(!rst) begin
        for(ii = 0; ii < 60; ii=ii+1) begin
            registers[ii] <= 16'd0;
        end
    end else begin
        if(RegWrite) begin // General register writes
            registers[RegAddr] <= wdata;
        end
        if(WriteA) begin
            //$display("W-AGC REG_FILE  -> A update = 0x%H", wdata);
            registers[A] <= wdata;
        end
        if(WriteQ) begin
            //$display("W-AGC REG_FILE  -> Q update = 0x%H", wdata);
            registers[Q] <= wdata;
        end
    end
end

always_ff @(posedge clk, negedge rst) begin // Reads, Async active-low reset
    if(!rst) begin
        rdata <= 16'b0;
    end else begin
        case(RegAddr)
            BB: begin
                rdata <= {FB, 7'b0, EB}; // Psuedo register
            end
            ZERO: begin
                rdata <= 16'b0;
            end
            default: begin
                rdata <= registers[RegAddr];
            end
        endcase
    end
end




endmodule