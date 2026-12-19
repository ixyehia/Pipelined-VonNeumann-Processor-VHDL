library ieee;
use ieee.std_logic_1164.all;
use work.cpu_pkg.all;

-- d: what Decode needs from the instruction in IF/ID.
-- x: datapath controls, decoded at the start of EX1 from the (opcode, phase) pair
--    carried in ID/EX1. ph is the micro-op number of SWAP and INT, or "shift by
--    zero" for SHL/SHR. ADD, SUB, AND, CMP and STD read both registers and always
--    arrive with ph = 1.
entity control_unit is
    port (
        d_op : in  opcode;
        x_op : in  opcode;
        x_ph : in  std_logic;
        d    : out dec_ctrl;
        x    : out ex_ctrl
    );
end entity control_unit;

architecture rtl of control_unit is

    constant PASS_B : ex_ctrl := (
        xsel => "11", ysel => "00", cin => '0', bsel => "00",
        fl_nz => '0', fl_c => '0', setc => '0', out_en => '0', ea_a => '0', swap2 => '0',
        mem => '0', wr => '0', stk => '0', regwr => '0', restfl => '0', jcc => '0');

begin

    process (d_op)
        variable v : dec_ctrl;
    begin
        v := (others => '0');
        v.two_word := d_op(4) and not (d_op(3) and d_op(2));
        case d_op is
            when OP_HLT =>
                v.is_hlt := '1';
                v.blocks := '1';
            when OP_NOT | OP_INC | OP_OUT | OP_MOV | OP_PUSH | OP_IADD | OP_LDD =>
                v.reads := '1';
            when OP_ADD | OP_SUB | OP_AND | OP_CMP | OP_STD =>
                v.reads   := '1';
                v.two_src := '1';
            when OP_SWAP =>
                v.reads   := '1';
                v.multi   := '1';
                v.is_swap := '1';
            when OP_SHL | OP_SHR =>
                v.reads    := '1';
                v.multi    := '1';
                v.is_shift := '1';
            when OP_CALL =>
                v.uncond     := '1';
                v.stack_word := '1';
            when OP_JMP =>
                v.uncond := '1';
            when OP_JZ | OP_JN | OP_JC =>
                v.cond := '1';
            when OP_RET | OP_RTI =>
                v.blocks := '1';
            when OP_INT =>
                v.multi      := '1';
                v.is_int     := '1';
                v.blocks     := '1';
                v.stack_word := '1';
            when others =>
                null;
        end case;
        d <= v;
    end process;

    process (x_op, x_ph)
        variable v : ex_ctrl;
    begin
        v := PASS_B;
        case x_op is
            when OP_SETC =>
                v.setc := '1';
            when OP_NOT =>
                v.ysel  := "01";
                v.fl_nz := '1';
                v.regwr := '1';
            when OP_INC =>
                v.xsel  := "00";
                v.ysel  := "11";
                v.cin   := '1';
                v.fl_nz := '1';
                v.fl_c  := '1';
                v.regwr := '1';
            when OP_IN =>
                v.bsel  := "10";
                v.regwr := '1';
            when OP_OUT =>
                v.out_en := '1';
            when OP_MOV =>
                v.regwr := '1';
            when OP_SWAP =>
                v.regwr := '1';
                v.swap2 := x_ph;
            when OP_PUSH =>
                v.mem := '1';
                v.wr  := '1';
                v.stk := '1';
            when OP_POP =>
                v.mem   := '1';
                v.stk   := '1';
                v.regwr := '1';
            when OP_ADD =>
                if x_ph = '1' then
                    v.xsel  := "00";
                    v.bsel  := "11";
                    v.fl_nz := '1';
                    v.fl_c  := '1';
                    v.regwr := '1';
                end if;
            when OP_SUB | OP_CMP =>
                if x_ph = '1' then
                    v.xsel  := "00";
                    v.ysel  := "01";
                    v.cin   := '1';
                    v.bsel  := "11";
                    v.fl_nz := '1';
                    v.fl_c  := '1';
                    if x_op = OP_SUB then
                        v.regwr := '1';
                    end if;
                end if;
            when OP_AND =>
                if x_ph = '1' then
                    v.ysel  := "10";
                    v.bsel  := "11";
                    v.fl_nz := '1';
                    v.regwr := '1';
                end if;
            when OP_IADD =>
                v.xsel  := "00";
                v.bsel  := "01";
                v.fl_nz := '1';
                v.fl_c  := '1';
                v.regwr := '1';
            when OP_SHL =>
                v.xsel  := "00";
                v.ysel  := x_ph & x_ph;
                v.fl_nz := '1';
                v.fl_c  := '1';
                v.regwr := '1';
            when OP_SHR =>
                v.xsel  := '0' & not x_ph;
                v.ysel  := "11";
                v.fl_nz := '1';
                v.regwr := '1';
            when OP_LDM =>
                v.bsel  := "01";
                v.regwr := '1';
            when OP_LDD =>
                v.mem   := '1';
                v.regwr := '1';
                v.ea_a  := '1';
            when OP_STD =>
                if x_ph = '1' then
                    v.bsel := "11";
                    v.mem  := '1';
                    v.wr   := '1';
                    v.ea_a := '1';
                end if;
            when OP_CALL =>
                v.bsel := "01";
                v.mem  := '1';
                v.wr   := '1';
                v.stk  := '1';
            when OP_JZ | OP_JN | OP_JC =>
                v.jcc := '1';
            when OP_RET =>
                v.mem := '1';
                v.stk := '1';
            when OP_RTI =>
                v.mem    := '1';
                v.stk    := '1';
                v.restfl := '1';
            when OP_INT =>
                v.mem := '1';
                if x_ph = '0' then
                    v.bsel := "01";
                    v.wr   := '1';
                    v.stk  := '1';
                end if;
            when others =>
                null;
        end case;
        x <= v;
    end process;

end architecture rtl;
