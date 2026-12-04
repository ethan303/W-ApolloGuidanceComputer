module wagc_top #(
    parameter PROGRAM_FILE = "",
    parameter RAM_TEST_FILE = "",
    parameter TOP_ROM_ADDR_WIDTH = 16,
    parameter TOP_RAM_ADDR_WIDTH = 11,
    parameter TOP_DATA_WIDTH = 16
)(
    input logic clk,
    input logic rst
);

// Note: I am not implementing odd parity generation and checking for this microarchitecture

typedef enum logic [1:0] {
    SECOP_SRC_REGF = 2'b00,
    SECOP_SRC_ROM  = 2'b01,
    SECOP_SRC_RAM  = 2'b10
} alu_secop_src_t;

// Internal logic signals
logic [11:0] eff_addr;
logic [15:0] rom_addr_eff;
logic [10:0] ram_addr_eff;
logic [11:0] reg_addr_eff;
logic [4:0] alu_opcode;
logic [15:0] accumulator;
logic [15:0] rom_rdata;
logic [15:0] ram_rdata;
logic [15:0] reg_rdata;
logic [15:0] BB_reg;
logic [15:0] reg_wdata;
logic [15:0] alu_secop;
logic [11:0] MAD_in_addr;
logic [1:0] alu_secop_src;
logic write_in;
logic ram_write;
logic reg_write;
logic fetch;
logic ins_src;
logic [1:0] pc_src;
logic reg_wdata_src;
logic write_a;
logic write_q;

// Top-level registers
logic write_alu_res, write_zreg, write_ir;
reg [15:0] IR;
reg [15:0] ALURes;
reg [11:0] ZReg; // PC

logic [15:0] IR_next;
logic [15:0] ALURes_next;
logic [15:0] ZReg_next;

// MUX signals
always_comb begin
    IR_next     = (ins_src)       ? ram_rdata : rom_rdata; // tied to 0 now (ROM)
    MAD_in_addr = (fetch)         ? ZReg      : eff_addr;
    reg_wdata   = (reg_wdata_src) ? ALURes    : ram_rdata; // 1 = ALURes, 0 = ram_rdata
    case(reg_wdata_src)
        2'b00:   reg_wdata = ZReg;
        2'b01:   reg_wdata = ALURes;
        2'b10:   reg_wdata = ram_rdata;
        default: reg_wdata = 16'b0;
    endcase
    case(pc_src)
        2'b00:   ZReg_next = (ZReg + 1);
        2'b01:   ZReg_next = ALURes; 
        2'b10:   ZReg_next = eff_addr;  // Branch addr from control unit instruction
        default: ZReg_next = 16'b0;
    endcase
    case(alu_secop_src)
        SECOP_SRC_REGF: alu_secop = reg_rdata;
        SECOP_SRC_RAM:  alu_secop = ram_rdata;
        SECOP_SRC_ROM:  alu_secop = rom_rdata;
        default:        alu_secop = 16'b0; // Should never happen, need this for latch?
    endcase
end

always @(posedge clk, negedge rst) begin // Do these only need to be written when PROC_STATE == WRITEBACK?
    if(!rst) begin // Async active low reset
        IR     <= 16'b0;
        ALURes <= 16'b0;
        ZReg   <= 16'o4000; // Base addr (fixed rom) for program
    end else begin
        IR     <= (write_ir)      ? IR_next : IR;
        ALURes <= (write_alu_res) ? ALURes_next : ALURes;
        ZReg   <= (write_zreg)    ? ZReg_next : ZReg;

        //$display("ZReg WRITE -> 0x%H", ZReg_next);
    end 
end

wagc_rom #(
    .PROGRAM_FILE (PROGRAM_FILE),
    .DATA_WIDTH (TOP_DATA_WIDTH),
    .ROM_ADDR_WIDTH (TOP_ROM_ADDR_WIDTH)
) fixed_mem (
    .clk,
    .raddr(rom_addr_eff),
    .rdata(rom_rdata)
);

wagc_ram #(
    .DATA_WIDTH (TOP_DATA_WIDTH),
    .RAM_ADDR_WIDTH (TOP_RAM_ADDR_WIDTH),
    .TB_FILE    (RAM_TEST_FILE) // Empty for no file
) erasable_mem (
    .clk,
    .EMemWrite(ram_write),
    .addr(ram_addr_eff),
    .wdata(ALURes),
    .rdata(ram_rdata)
);

wagc_reg_file reg_file (
    .clk,
    .rst,
    .RegWrite(reg_write),
    .WriteA(write_a),
    .WriteQ(write_q),
    .RegAddr(reg_addr_eff),
    .wdata(reg_wdata),
    .BBReg(BB_reg),
    .AReg(accumulator),
    .rdata(reg_rdata)
);

wagc_mad mem_addr_decoder (
    .InputAddr(MAD_in_addr),
    .BB(BB_reg),
    .FEXT(),
    .WriteIncoming(write_in),
    .Fetch(fetch),
    .RegAddr(reg_addr_eff),
    .FMemAddr(rom_addr_eff),
    .EMemAddr(ram_addr_eff),
    .EMemWrite(ram_write),
    .RegWrite(reg_write)
);

wagc_alu alu (
    .ALUOp(alu_opcode),
    .A(accumulator),
    .SecOp(alu_secop),
    .result(ALURes_next)
);

wagc_ctrl_unit ctrl_unit (
    .clk,
    .rst,
    .IR_in(IR),
    .effective_addr(eff_addr),
    .ALUOp(alu_opcode),
    .WriteIncoming(write_in),
    .Fetch(fetch),
    .WriteA(write_a),
    .WriteQ(write_q),
    .InsSrc(ins_src), // TIE ZERO FOR NOW, EXECUTE ONLY FROM ROM 
    .RegWDataSrc(reg_wdata_src),
    .PCSrc(pc_src),
    .ALUSecOpSrc(alu_secop_src),
    .WriteALURes(write_alu_res),
    .WriteZReg(write_zreg),
    .WriteIR(write_ir)
);


endmodule