library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

-- Every operation goes through one 32-bit adder: r = X + Y + cin.
--   xsel: 00 A, 01 A >> 1, 1- zero
--   ysel: 00 B, 01 not B, 10 A and B, 11 zero
-- A is register port A; B is port A, Imm, IN.PORT or register port B (Rsrc2).
-- SUB is A + not B + 1 (c is returned as
-- borrow), SHL is A + A and SHR is A >> 1, one bit per micro-op.
entity alu is
    port (
        a    : in  word;
        b    : in  word;
        xsel : in  sel2;
        ysel : in  sel2;
        cin  : in  std_logic;
        r    : out word;
        c    : out std_logic;
        n    : out std_logic;
        z    : out std_logic
    );
end entity alu;

architecture rtl of alu is
    signal x, y, res : word;
    signal ci  : unsigned(0 downto 0);
    signal sum : unsigned(32 downto 0);
    signal sub : std_logic;
begin

    with xsel select x <=
        a                    when "00",
        '0' & a(31 downto 1) when "01",
        (others => '0')      when others;

    with ysel select y <=
        b               when "00",
        not b           when "01",
        a and b         when "10",
        (others => '0') when others;

    ci(0) <= cin;
    sum   <= ('0' & unsigned(x)) + ('0' & unsigned(y)) + ci;
    res   <= std_logic_vector(sum(31 downto 0));
    sub   <= '1' when ysel = "01" else '0';

    r <= res;
    c <= sum(32) xor sub;
    n <= res(31);
    z <= '1' when res = x"00000000" else '0';

end architecture rtl;
