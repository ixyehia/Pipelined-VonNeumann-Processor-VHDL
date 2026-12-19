library ieee;
use ieee.std_logic_1164.all;
use work.cpu_pkg.all;

-- 00 register file, 01 EX2 (EX1/EX2.Result), 10 MEM (load data or result).
-- skip: the second half of SWAP reads the old Rd, so it must not take the value
-- its own first half is carrying in EX2.
entity forwarding_unit is
    port (
        rs     : in  reg_id;
        skip   : in  std_logic;
        rd_ex2 : in  reg_id;
        rw_ex2 : in  std_logic;
        rd_mem : in  reg_id;
        rw_mem : in  std_logic;
        fwd    : out sel2
    );
end entity forwarding_unit;

architecture rtl of forwarding_unit is
begin

    fwd <= "01" when rw_ex2 = '1' and skip = '0' and rs = rd_ex2 else
           "10" when rw_mem = '1' and rs = rd_mem else
           "00";

end architecture rtl;
