library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

-- R0..R7 in flip-flops with two read ports, read in EX1 (ID/EX1.Rsrc1, Rsrc2).
-- WB writes on the falling edge, so the instruction in EX1 reads the new value
-- in the second half of the same cycle and WB needs no forwarding.
entity regfile is
    port (
        clk   : in  std_logic;
        reset : in  std_logic;
        we    : in  std_logic;
        wa    : in  reg_id;
        wd    : in  word;
        ra    : in  reg_id;
        rb    : in  reg_id;
        qa    : out word;
        qb    : out word
    );
end entity regfile;

architecture rtl of regfile is
    type bank_t is array (0 to 7) of word;
    signal bank : bank_t;
begin

    process (clk, reset)
    begin
        if reset = '1' then
            bank <= (others => (others => '0'));
        elsif falling_edge(clk) then
            if we = '1' then
                bank(to_integer(unsigned(wa))) <= wd;
            end if;
        end if;
    end process;

    qa <= bank(to_integer(unsigned(ra)));
    qb <= bank(to_integer(unsigned(rb)));

end architecture rtl;
