module wagc_mad ( // Memory Address Decoder
    input  logic [11:0] InputAddr,
    input  logic [15:0] BB,
    input  logic FEXT,
    input  logic WriteIncoming,
    input  logic Fetch,
    output logic  [11:0]  RegAddr,
    output logic  [15:0] FMemAddr,
    output logic  [10:0] EMemAddr,
    output logic  EMemWrite,
    output logic  RegWrite
);

// Memory address space & Range
/*
RegAddr   - Erasable only (RAM)  11 bits -> 0000-0060
EMemAddr  - Erasable only (RAM)  11 bits -> 0061-1777
FMemAddr  - Fixed only    (ROM)  16 bits -> 2000-7777

Physical address widths (after bank translation):
EMemAddr: 11 bits     // 2K words, 8 banks x 256 words    (word offset was 8 bits)
FMemAddr: 16 bits     // 36K words, 36 banks x 1024 words (word offset was 10 bits)

Logical address input to MAD: 12 bits
*/

logic [4:0] FB;
logic [2:0] EB;
assign FB = BB[15:11];
assign EB = BB[2:0];

// Decode address
always_comb begin
    // latch prevention
    RegAddr   = 12'b0;
    FMemAddr  = 16'b0;
    EMemAddr  = 11'b0;
    EMemWrite = 1'b0;
    RegWrite  = 1'b0;
   if(InputAddr < 12'o0061) begin // Register Addr
        RegWrite = WriteIncoming;
        RegAddr  = InputAddr;
   end else if(InputAddr < 12'o2000) begin // RAM Addr
        // Do we need to apply bank bits?
        // We decide based on S register, which in this case is InputAddr
        EMemWrite = WriteIncoming;
        if(InputAddr >= 12'o1400 && InputAddr <= 12'o1777) begin
            // Switched Erasable RAM
            // Least significant 8 bits become offset within 256 word bank
            EMemAddr = {EB[2:0], InputAddr[7:0]};
        end else begin
            // Non-Switched Erasable RAM
            EMemAddr = InputAddr[10:0];
        end
   end else if(InputAddr <= 12'o7777) begin // ROM Addr
        if(InputAddr >= 12'o2000 && InputAddr <= 12'o3777) begin
            // Switchable Fixed Memory
            if(FB[4:3] == 2'b11) begin
                FMemAddr = {FEXT, 2'b00, FB[2:0], InputAddr[9:0]};
            end else begin
                FMemAddr = {1'b0, FB[4:0], InputAddr[9:0]};
            end
        end else begin
            // Fixed-Fixed Memory (bit 12 is 1)
            // Passed directly to bank 2 and 3
            FMemAddr = {4'b0000, InputAddr[11:0]};
        end
   end
end


endmodule