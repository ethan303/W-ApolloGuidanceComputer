`timescale 1ns/10ps
module wagc_alu_tb;

    logic [15:0] A, SecOp, result;
    logic [4:0] ALUOp;
    typedef enum logic [4:0] {
        AD   = 5'b00000,
        MASK = 5'b00001
    } alu_op_t;
    typedef struct {
        alu_op_t ALUOp;
        logic [15:0] A;
        logic [15:0] SecOp;
        logic [15:0] expected_result;
    } alu_tv_t;

    alu_tv_t alu_tvs[0:6] = '{
        '{AD, 16'h0005, 16'h0003, 16'h0008},
        '{AD, 16'h1234, 16'h0000, 16'h1234},
        '{AD, 16'hFFFE, 16'h0001, 16'hFFFF}, // Negative 0
        '{AD, 16'hFFFF, 16'h0001, 16'h0001}, // End around carry test
        '{AD, 16'hFFFF, 16'h0000, 16'hFFFF}, // Negative 0 plus Positive 0
        '{AD, 16'h8000, 16'h8000, 16'h0001}, // End around carry again
        '{AD, 16'h2FFF, 16'h0001, 16'h3000}
    };

    wagc_alu alu_dut (
        .ALUOp,
        .A,
        .SecOp,
        .result
    );

    initial begin
        // Let's just test what we are using for now
        foreach (alu_tvs[i]) begin
            ALUOp  = alu_tvs[i].ALUOp;
            A      = alu_tvs[i].A;
            SecOp  = alu_tvs[i].SecOp;
            #1;
            assert(result == alu_tvs[i].expected_result) $display("TV %d PASS", i);
            else $error("TV %d FAIL, expected=%h observed=%h", i, alu_tvs[i].expected_result, result);
        end
    end



endmodule