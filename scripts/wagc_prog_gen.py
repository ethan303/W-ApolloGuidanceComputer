import struct
import sys
# YUL_BIN = "../rtl/top/wagc_test.agc.bin"
WAGC_HEX_OUT    = "rtl/top/mem/wagc_prog.hex"
WAGC_ROM_SIZE_B = 73728
WAGC_WORD_SIZE  = 2
def parse_yul_bin(in_bin_file):
    prog_out = []
    yul_bin_fmt = ">H" # from google, yaYUL is big endian encoding?
    with open(in_bin_file, "rb") as yul_bin:
        #print(f"YUL BIN SIZE: {len(yul_bin.read())}")
        while ins := yul_bin.read(WAGC_WORD_SIZE):
            fmtted_ins = struct.unpack(yul_bin_fmt, ins) # one element tuple here
            final_ins = hex(fmtted_ins[0] >> 1)[2:] # strips off 0x part
            prog_out.append(final_ins)
    return prog_out

def chunks(lst, n): # from stack overflow, looks to be correct for chunking data
    """Yield successive n-sized chunks from lst."""
    for i in range(0, len(lst), n):
        yield lst[i:i + n]

def write_sim_hex(hex_in):
    # Converted data is written in weird banking formats that yaYUL assembler does
    # need to reorder the banks normally for my memory structure, this is per ChatGPT
    bank_size_w = 1024 # words per bank
    bank_size_b = bank_size_w * WAGC_WORD_SIZE
    num_banks = int(WAGC_ROM_SIZE_B / (bank_size_b))
    yul_bank_order = [2, 3, 0, 1, *range(4, 36)] # with this order, only need to reorder the first 4
    with open(WAGC_HEX_OUT, "w") as wagc_out_hex:
        banked_hex_in = list(chunks(hex_in, bank_size_w)) # using list, returns all generators in a list?
        if(len(banked_hex_in) != num_banks):
            raise ValueError(f"WAGC_PROG_GEN: ERROR, num_banks mismatch, len(banked_hex_in)={len(banked_hex_in)}, num_banks={num_banks}")
        unsorted_banks = {yul_bank_order[i] : banked_hex_in[i] for i in range(len(banked_hex_in))}
        sorted_banks   = (sorted(unsorted_banks.items())[k][1] for k in range(num_banks)) # sorts by keys
        for bank in sorted_banks:
            for word in bank:
                wagc_out_hex.write(str(word))
                wagc_out_hex.write("\n")

            


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("WAGC PROG MEM GEN: ERROR, expected YUL binary file")
        sys.exit(1)
    yul_bin_file = sys.argv[1]

    output_mem = parse_yul_bin(yul_bin_file)
    #print(f"Length of output_mem: {len(output_mem)}")
    write_sim_hex(output_mem)
    print("WAGC_PROG_GEN: Generated hex file in rtl/top/mem directory")
    sys.exit(0)



