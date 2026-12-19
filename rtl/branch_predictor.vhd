library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- 16-entry table of 2-bit saturating counters, used only when DYNAMIC_BP is on.
entity branch_predictor is
    port (
        clk       : in  std_logic;
        reset     : in  std_logic;
        rd_idx    : in  std_logic_vector(3 downto 0);
        taken     : out std_logic;
        upd_en    : in  std_logic;
        upd_idx   : in  std_logic_vector(3 downto 0);
        upd_taken : in  std_logic
    );
end entity branch_predictor;

architecture rtl of branch_predictor is
    type bht_t is array (0 to 15) of unsigned(1 downto 0);
    signal bht : bht_t;
begin

    taken <= bht(to_integer(unsigned(rd_idx)))(1);

    process (clk, reset)
        variable cnt : unsigned(1 downto 0);
    begin
        if reset = '1' then
            bht <= (others => "01");
        elsif rising_edge(clk) then
            if upd_en = '1' then
                cnt := bht(to_integer(unsigned(upd_idx)));
                if upd_taken = '1' and cnt /= "11" then
                    cnt := cnt + 1;
                elsif upd_taken = '0' and cnt /= "00" then
                    cnt := cnt - 1;
                end if;
                bht(to_integer(unsigned(upd_idx))) <= cnt;
            end if;
        end if;
    end process;

end architecture rtl;
