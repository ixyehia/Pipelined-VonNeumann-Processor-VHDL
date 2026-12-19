library ieee;
use ieee.std_logic_1164.all;

package cpu_pkg is

    subtype word   is std_logic_vector(31 downto 0);
    subtype addr12 is std_logic_vector(11 downto 0);
    subtype reg_id is std_logic_vector(2 downto 0);
    subtype opcode is std_logic_vector(4 downto 0);
    subtype sel2   is std_logic_vector(1 downto 0);

    constant OP_NOP  : opcode := "00000";
    constant OP_HLT  : opcode := "00001";
    constant OP_SETC : opcode := "00010";
    constant OP_NOT  : opcode := "00100";
    constant OP_INC  : opcode := "00101";
    constant OP_IN   : opcode := "00110";
    constant OP_OUT  : opcode := "00111";
    constant OP_MOV  : opcode := "01000";
    constant OP_SWAP : opcode := "01001";
    constant OP_PUSH : opcode := "01010";
    constant OP_POP  : opcode := "01011";
    constant OP_ADD  : opcode := "01100";
    constant OP_SUB  : opcode := "01101";
    constant OP_AND  : opcode := "01110";
    constant OP_CMP  : opcode := "01111";
    constant OP_IADD : opcode := "10000";
    constant OP_SHL  : opcode := "10001";
    constant OP_SHR  : opcode := "10010";
    constant OP_LDM  : opcode := "10011";
    constant OP_LDD  : opcode := "10100";
    constant OP_STD  : opcode := "10101";
    constant OP_CALL : opcode := "10111";
    constant OP_JZ   : opcode := "11000";
    constant OP_JN   : opcode := "11001";
    constant OP_JC   : opcode := "11010";
    constant OP_JMP  : opcode := "11011";
    constant OP_RET  : opcode := "11100";
    constant OP_RTI  : opcode := "11101";
    constant OP_INT  : opcode := "11110";

    constant INT_HW_WORD : word := x"F0000002";

    type dec_ctrl is record
        two_word   : std_logic;
        reads      : std_logic;
        multi      : std_logic;
        two_src    : std_logic;
        is_int     : std_logic;
        is_swap    : std_logic;
        is_shift   : std_logic;
        is_hlt     : std_logic;
        blocks     : std_logic;
        uncond     : std_logic;
        cond       : std_logic;
        stack_word : std_logic;
    end record;

    type ex_ctrl is record
        xsel   : sel2;
        ysel   : sel2;
        cin    : std_logic;
        bsel   : sel2;
        fl_nz  : std_logic;
        fl_c   : std_logic;
        setc   : std_logic;
        out_en : std_logic;
        ea_a   : std_logic;
        swap2  : std_logic;
        mem    : std_logic;
        wr     : std_logic;
        stk    : std_logic;
        regwr  : std_logic;
        restfl : std_logic;
        jcc    : std_logic;
    end record;

end package cpu_pkg;
