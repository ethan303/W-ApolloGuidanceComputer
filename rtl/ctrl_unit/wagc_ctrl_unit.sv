module wagc_ctrl_unit (
    input  logic clk,
    input  logic rst,
    input  logic [15:0] IR_in,
    output logic [11:0] effective_addr,
    output logic [4:0] ALUOp,
    output logic WriteIncoming,
    output logic Fetch,
    output logic WriteA,
    output logic WriteQ,
    output logic InsSrc,
    output logic RegWDataSrc,
    output logic [1:0] PCSrc,
    output logic [1:0] ALUSecOpSrc,
    output logic WriteALURes,
    output logic WriteZReg,
    output logic WriteIR
);

assign InsSrc = 0; // TIE LOW FOR NOW (ONLY EXECUTE FROM ROM)

initial begin
    $monitor("W-AGC -> EXTEND=%b", EXTEND);
end

typedef enum logic [1:0] {
    FETCH     = 2'b00,
    DECODE    = 2'b01,
    EXECUTE   = 2'b10,
    WRITEBACK = 2'b11
} multicycle_state_t;

typedef enum logic [2:0] {
    OP_TC_K    = 3'o0,
    OP_GROUP_1 = 3'o1, // TC_F instruction if QC != 0 (CCS == 0, but not implementing currently)
    OP_GROUP_2 = 3'o2, // DAS, LXCH, INCR, ADS for QC=0, 1, ... respectively
    OP_AD_K    = 3'o6,
    OP_MASK_K  = 3'o7,

    OP_GROUP_B = 3'o13 // 0xB in hex opcode
} ins_opcode_t;

typedef enum logic [4:0] {
    ALU_OP_AD   = 5'b00000,
    ALU_OP_MASK = 5'b00001,
    ALU_OP_NOP  = 5'b00010,
    ALU_OP_INCR = 5'b00011
} alu_op_t;

typedef enum logic [1:0] {
    SECOP_SRC_REGF = 2'b00,
    SECOP_SRC_ROM  = 2'b01,
    SECOP_SRC_RAM  = 2'b10
} alu_secop_src_t;

typedef struct {
    ins_opcode_t i_opcode;
    logic i_write_a;
    logic i_write_q;
    logic i_write_incoming;
    logic [1:0] i_reg_wdata_src; // 2 = ram_rdata,   1 = ALURes, 0 = ZReg
    logic [1:0] i_pc_src;        // 2 = branch_addr, 1 = ALURes, 0 = ZReg + 1 (calculated)
    alu_op_t i_alu_opcode;
} ins_execution_t;


reg EXTEND;
logic EXTEND_next;

// Instruction list
ins_execution_t curr_ins; // current instruction being executed

/* ------ BASIC INSTRUCTIONS ------ */
                              // Opcode   WriteA  WriteQ  WriteIn  RegWDataSrc  PCSrc   ALUOpcode
ins_execution_t INS_AD_K   = '{OP_AD_K,    1'b1,  1'b0,   1'b0,    2'b01,       2'b00,  ALU_OP_AD};
ins_execution_t INS_MASK_K = '{OP_MASK_K,  1'b1,  1'b0,   1'b0,    2'b01,       2'b00,  ALU_OP_MASK};
ins_execution_t INS_TC_K   = '{OP_TC_K,    1'b0,  1'b1,   1'b0,    2'b00,       2'b10,  ALU_OP_NOP};
ins_execution_t INS_TCF_F  = '{OP_GROUP_1, 1'b0,  1'b0,   1'b0,    2'b00,       2'b10,  ALU_OP_NOP};
ins_execution_t INS_BZF_F  = '{OP_GROUP_B, 1'b0,  1'b0,   1'b0,    2'b00,       2'b00,  ALU_OP_NOP};
ins_execution_t INS_INCR_E = '{OP_GROUP_2, 1'b0,  1'b0,   1'b1,    2'b01,       2'b00,  ALU_OP_INCR};

/* ------ EXTRACODE INSTRUCTIONS ------*/
// ins_execution_t INS_SU_E   = '{};
// ins_execution_t INS_ADS_E  = '{};

multicycle_state_t c_wagc_state;
multicycle_state_t n_wagc_state;
always_ff @(posedge clk, negedge rst) begin
    if(!rst) begin // Async active-low reset
        c_wagc_state <= FETCH;
        EXTEND       <= 1'b0;
    end else begin
        EXTEND       <= EXTEND_next;
        c_wagc_state <= n_wagc_state;
    end
end

logic [2:0] opcode;
logic [1:0] QC;

assign opcode = IR_in[14:12]; // MSb is parity
assign QC     = IR_in[11:10]; // used for respective instructions

always_comb begin
    
    n_wagc_state    = FETCH; // Prevent latches
    WriteA          = 1'b0;
    WriteQ          = 1'b0;
    ALUOp           = 5'b0;
    WriteIncoming   = 1'b0;
    PCSrc           = 2'b0;
    Fetch           = 1'b0;
    ALUSecOpSrc     = 2'b0;
    WriteIR         = 1'b0;
    WriteALURes     = 1'b0;
    WriteZReg       = 1'b0;
    EXTEND_next     = 1'b0; // Override through EXTEND instruction
    effective_addr  = IR_in[11:0];
    RegWDataSrc     = 1'b0;
    case(opcode) // Opcode decoding
        OP_TC_K: begin // TCK
            if(c_wagc_state == DECODE)
                $display("W-AGC CTRL_UNIT -> DECODING TC_K");
            // Note: special cases of K = 3, 4, 6 are for interrupt handling
            // TC 6 == EXTEND instruction
            if(effective_addr == 12'o6) begin
                EXTEND_next = 1'b1;
            end
            curr_ins = INS_TC_K;
        end
        OP_GROUP_1: begin // CCS, TCF
            if(QC != 2'b00) begin // Basic instruction case
                if(c_wagc_state == DECODE)
                    $display("W-AGC CTRL_UNIT -> DECODING TCF_F");
                // TCF
                curr_ins = INS_TCF_F;
            end else begin
                // CCS
                // TODO: Implement instruction
            end
        end
        OP_GROUP_2: begin
            if(QC == 2'b10) begin // INCR_E
                if(c_wagc_state == DECODE)
                    $display("W-AGC CTRL_UNIT -> DECODING INCR_E");
                curr_ins = INS_INCR_E;
                effective_addr = {2'b00, IR_in[9:0]};
            end
        end
        OP_AD_K: begin
            if(c_wagc_state == DECODE)
                $display("W-AGC CTRL_UNIT -> DECODING AD_K");
            curr_ins = INS_AD_K;
        end
        OP_MASK_K: begin
            if(c_wagc_state == DECODE)
                $display("W-AGC CTRL_UNIT -> DECODING MASK_K");
            curr_ins = INS_MASK_K;
        end

        OP_GROUP_B: begin
            if(QC != 2'b00) begin // Basic instruction case
                if(c_wagc_state == DECODE)
                    $display("W-AGC CTRL_UNIT -> DECODING BZF_F");
                // BZF
                curr_ins = INS_BZF_F;
            end else begin // Extracode
                // DV
            end
        end
        default: begin
            $display("DECODE -> ERROR, INSTRUCTION NOT RECOGNIZED");
            curr_ins = '{3'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 5'b0}; // To prevent latches
        end
    endcase
    
    case(c_wagc_state)
            FETCH: begin
                Fetch = 1'b1;
                WriteIR = 1'b1;
                n_wagc_state = DECODE;
            end
            DECODE: begin
                // This is really just another cycle to allow memory reads
                n_wagc_state = EXECUTE;
            end
            EXECUTE: begin // Decode and execute in the same stage
                //$display("Executing instruction with opcode -> %d", curr_ins.i_opcode);
                if(effective_addr <= 12'o0061) begin
                    ALUSecOpSrc = SECOP_SRC_REGF;
                end else if(effective_addr <= 12'o2000) begin
                    ALUSecOpSrc = SECOP_SRC_RAM; // 0 = RAM
                end else if (effective_addr <= 12'o7777) begin
                    ALUSecOpSrc = SECOP_SRC_ROM; // 1 = ROM
                end
                ALUOp         = curr_ins.i_alu_opcode;
                WriteALURes   = 1'b1;
                n_wagc_state  = WRITEBACK;
            end
            WRITEBACK: begin
                PCSrc         = curr_ins.i_pc_src; // Hardwire to 0 (ZReg+1) for now since no TC ins
                RegWDataSrc   = curr_ins.i_reg_wdata_src;
                WriteA        = curr_ins.i_write_a;
                WriteQ        = curr_ins.i_write_q;
                WriteIncoming = curr_ins.i_write_incoming;
                WriteZReg     = 1'b1;
                n_wagc_state  = FETCH;
            end
        endcase

end



endmodule