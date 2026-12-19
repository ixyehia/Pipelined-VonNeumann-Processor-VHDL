library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity memory is
    port (
        clk  : in  std_logic;
        we   : in  std_logic;
        addr : in  addr12;
        din  : in  word;
        q    : out word
    );
end entity memory;

architecture rtl of memory is
    type ram_t is array (0 to 4095) of word;
    signal ram : ram_t := (others => (others => '0'));
    attribute ramstyle : string;
    attribute ramstyle of ram : signal is "M10K";
    attribute ram_init_file : string;
    attribute ram_init_file of ram : signal is "program.mif";
begin

    process (clk)
    begin
        if rising_edge(clk) then
            if we = '1' then
                ram(to_integer(unsigned(addr))) <= din;
            end if;
            q <= ram(to_integer(unsigned(addr)));
        end if;
    end process;

end architecture rtl;
