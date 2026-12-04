module wagc_alu (
    input  logic [4:0] ALUOp,
    input  logic [15:0] A,
    input  logic [15:0] SecOp,
    output logic [15:0] result
);

// Stretch goal is comparative analysis between Legacy adder, for now we will
// just implement using synthesized generated one
typedef enum logic [4:0] {
    AD   = 5'b00000,
    MASK = 5'b00001,
    NOP  = 5'b00010,
    INCR = 5'b00011,
    SU   = 5'b00100
} alu_op_t;

logic [16:0] temp_result;
logic [15:0] SecOp_se; 

always_comb begin
    temp_result = 17'b0;
    result      = 16'b0;
    case(ALUOp)
        AD: begin
            // One's complement addition with end-around carry
            //SecOp_se = {SecOp[14], SecOp[14:0]}; // No parity, sign extend if adding
            SecOp_se = SecOp; // Can't just blindly sign extend, depends on the source operand
            temp_result = {1'b0, A} + {1'b0, SecOp_se}; // Extend to 17 bits just in case?
            result = temp_result[15:0] + temp_result[16];
        end
        MASK: begin
            result = (A & SecOp);
        end
        NOP: begin
            // nothing
        end
        INCR: begin
            temp_result = {1'b0, 1'b1} + {1'b0, SecOp};
            result = temp_result[15:0] + temp_result[16];
        end
        SU: begin
            
        end

        default: begin /* NOP */ end
    endcase
end
endmodule