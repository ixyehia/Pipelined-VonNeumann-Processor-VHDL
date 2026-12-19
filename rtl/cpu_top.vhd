library ieee;
use ieee.std_logic_1164.all;
use work.cpu_pkg.all;

entity cpu_top is
    generic (
        DYNAMIC_BP : boolean := false
    );
    port (
        clk      : in  std_logic;
        reset    : in  std_logic;
        intr     : in  std_logic;
        in_port  : in  word;
        out_port : out word
    );
end entity cpu_top;

architecture rtl of cpu_top is
    signal mem_addr  : addr12;
    signal mem_we    : std_logic;
    signal mem_din   : word;
    signal mem_q     : word;
begin

    u_cpu : entity work.processor
        generic map (DYNAMIC_BP => DYNAMIC_BP)
        port map (
            clk      => clk,
            reset    => reset,
            intr     => intr,
            in_port  => in_port,
            out_port => out_port,
            mem_addr => mem_addr,
            mem_we   => mem_we,
            mem_din  => mem_din,
            mem_q    => mem_q
        );

    u_mem : entity work.memory
        port map (
            clk  => clk,
            we   => mem_we,
            addr => mem_addr,
            din  => mem_din,
            q    => mem_q
        );

end architecture rtl;
