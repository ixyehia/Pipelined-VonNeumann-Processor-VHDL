library ieee;
use ieee.std_logic_1164.all;
use work.cpu_pkg.all;

-- stall: IF/ID and PC hold.  issue: the instruction (or micro-op) in Decode
-- enters EX1 this cycle; otherwise a bubble goes in.
entity hazard_unit is
    port (
        valid    : in  std_logic;
        flush    : in  std_logic;
        mem_busy : in  std_logic;
        reads    : in  std_logic;
        two_word : in  std_logic;
        multi    : in  std_logic;
        last     : in  std_logic;
        rs       : in  reg_id;
        reads2   : in  std_logic;
        rt       : in  reg_id;
        ex_load  : in  std_logic;
        ex_rd    : in  reg_id;
        stall    : out std_logic;
        issue    : out std_logic
    );
end entity hazard_unit;

architecture rtl of hazard_unit is
    signal hit, hit2, load_use, wait2 : std_logic;
begin

    hit      <= '1' when rs = ex_rd else '0';
    hit2     <= '1' when rt = ex_rd else '0';
    load_use <= ex_load and ((reads and hit) or (reads2 and hit2));
    wait2    <= two_word and mem_busy;

    stall <= valid and (load_use or wait2 or (multi and not last));
    issue <= valid and not (load_use or wait2 or flush);

end architecture rtl;
