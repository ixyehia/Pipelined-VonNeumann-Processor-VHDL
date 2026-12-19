library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity processor is
    generic (
        DYNAMIC_BP : boolean := false
    );
    port (
        clk      : in  std_logic;
        reset    : in  std_logic;
        intr     : in  std_logic;
        in_port  : in  word;
        out_port : out word;
        mem_addr : out addr12;
        mem_we   : out std_logic;
        mem_din  : out word;
        mem_q    : in  word
    );
end entity processor;

architecture rtl of processor is

    signal boot1, run, mem_busy, halted, intr_d, pending : std_logic;
    signal pc, sp   : addr12;
    signal ccr      : std_logic_vector(2 downto 0);
    signal uc       : unsigned(4 downto 0);
    signal out_reg  : word;

    signal fd_valid : std_logic;
    signal fd_ir    : word;

    signal de_op    : opcode;
    signal de_ph    : std_logic;
    signal de_rd    : reg_id;
    signal de_rs    : reg_id;
    signal de_rt    : reg_id;
    signal de_imm   : word;

    signal ee_res   : word;
    signal ee_a12, ee_i12 : addr12;
    signal ee_rd    : reg_id;
    signal ee_mem, ee_wr, ee_stk, ee_rw, ee_rfl, ee_jcc, ee_pt : std_logic;
    signal ee_brc   : sel2;

    signal em_res   : word;
    signal em_rd    : reg_id;
    signal em_rw, em_ld, em_rfl : std_logic;

    signal mw_val   : word;
    signal mw_rd    : reg_id;
    signal mw_rw    : std_logic;

    signal boot0, fetch_ok, word2, fblock, inject, hold, redirect, load_q, valid_in : std_logic;
    signal inc      : unsigned(0 downto 0);
    signal pc_inc, pc_next, sp_step, sp_pm, data_addr : addr12;
    signal ir_in    : word;

    signal d_op     : opcode;
    signal d        : dec_ctrl;
    signal x        : ex_ctrl;
    signal pt, pred_t, sel_ret, sh_zero, last, ph_d, stall, issue, pend_clr : std_logic;
    signal uc_inc   : unsigned(4 downto 0);
    signal rd_d, rs_d : reg_id;
    signal vec      : addr12;
    signal imm_in   : word;

    signal rf_q, rf_q2, a_f, b_f, b_s, alu_r : word;
    signal alu_c0 : std_logic;
    signal a_rev, sh_w : word;
    signal sh_in, sh_out : unsigned(32 downto 0);
    signal sh_amt : natural range 0 to 31;
    signal fwd, fwd2 : sel2;
    signal alu_c, alu_n, alu_z, x_load, x_lpc : std_logic;
    signal ea_mask, x12 : addr12;
    signal ccr_next, clr : std_logic_vector(2 downto 0);

    signal cond, taken, flush, ee_lpc, m_lpc : std_logic;
    signal m_val    : word;

begin

    ---------------------------------------------------------------- Fetch
    boot0    <= not (boot1 or run);
    fetch_ok <= run and not mem_busy;
    word2    <= fd_valid and d.two_word;
    fblock   <= (fd_valid and d.blocks) or x_lpc or ee_lpc or halted;
    inject   <= pending and fetch_ok and not word2 and not fblock;
    hold     <= boot0 or stall or mem_busy or fblock or inject;

    -- pc_inc is PC+1 while fetching and PC while holding: it is also the
    -- return address of CALL, INT and the hardware interrupt.
    inc(0)   <= not hold;
    pc_inc   <= std_logic_vector(unsigned(pc) + inc);
    redirect <= fd_valid and pred_t and not hold;
    load_q   <= boot1 or m_lpc or redirect;

    pc_next <= x12                when flush = '1'  else
               mem_q(11 downto 0) when load_q = '1' else
               pc_inc;

    sp_step(11 downto 1) <= (others => ee_wr);
    sp_step(0)           <= '1';
    sp_pm     <= std_logic_vector(unsigned(sp) + unsigned(sp_step));
    data_addr <= x12    when ee_stk = '0' else
                 sp     when ee_wr = '1'  else
                 sp_pm;

    mem_addr <= data_addr when ee_mem = '1' else pc_next;
    mem_we   <= ee_wr;
    mem_din  <= ee_res;

    valid_in <= (fetch_ok and not word2 and not fblock) or inject;
    ir_in    <= INT_HW_WORD when inject = '1' else mem_q;

    ---------------------------------------------------------------- Decode
    d_op <= fd_ir(31 downto 27);

    u_cu : entity work.control_unit
        port map (d_op => d_op, x_op => de_op, x_ph => de_ph, d => d, x => x);

    sh_zero <= '1' when mem_q(4 downto 0) = "00000" else '0';
    uc_inc  <= uc + 1;
    last    <= uc(0) when d.is_shift = '0' else
               '1'   when sh_zero = '1' or uc_inc = unsigned(mem_q(4 downto 0)) else
               '0';
    ph_d    <= sh_zero when d.is_shift = '1' else uc(0) or d.two_src;

    pred_t  <= d.uncond or (d.cond and pt);
    x_load  <= x.mem and not x.wr and x.regwr;

    u_hz : entity work.hazard_unit
        port map (
            valid    => fd_valid,
            flush    => flush,
            mem_busy => mem_busy,
            reads    => d.reads,
            two_word => d.two_word,
            multi    => d.multi,
            last     => last,
            rs       => rs_d,
            reads2   => d.two_src,
            rt       => fd_ir(20 downto 18),
            ex_load  => x_load,
            ex_rd    => de_rd,
            stall    => stall,
            issue    => issue
        );

    -- Port A reads Rsrc1 for the two-source instructions and SWAP step 2, otherwise
    -- Rsrc2; port B always reads Rsrc2.
    rs_d    <= fd_ir(23 downto 21) when (uc(0) or d.two_src) = '1' else fd_ir(20 downto 18);
    rd_d    <= fd_ir(20 downto 18) when (d.is_swap and uc(0)) = '1' else fd_ir(26 downto 24);
    sel_ret <= d.stack_word or (d.cond and pt);
    vec     <= "0000000000" & not fd_ir(1) & (fd_ir(1) or fd_ir(0));

    -- CALL and INT carry their stack word {0, flags, return PC} in Imm.
    imm_in(31 downto 15) <= (others => '0') when d.stack_word = '1' else mem_q(31 downto 15);
    imm_in(14 downto 12) <= mem_q(14 downto 12) when d.stack_word = '0' else
                            ccr_next            when d.is_int = '1'     else
                            "000";
    imm_in(11 downto 0)  <= vec                when (d.is_int and uc(0)) = '1' else
                            pc_inc             when sel_ret = '1'              else
                            mem_q(11 downto 0);

    pend_clr <= issue and d.is_int and fd_ir(1) and not uc(0);

    g_dynamic : if DYNAMIC_BP generate
        signal de_pt : std_logic;
        signal de_bi, ee_bi : std_logic_vector(3 downto 0);
    begin
        u_bp : entity work.branch_predictor
            port map (
                clk       => clk,
                reset     => reset,
                rd_idx    => pc_inc(3 downto 0),
                taken     => pt,
                upd_en    => ee_jcc,
                upd_idx   => ee_bi,
                upd_taken => cond
            );

        process (clk)
        begin
            if rising_edge(clk) then
                de_pt <= pt;
                de_bi <= pc_inc(3 downto 0);
                ee_pt <= de_pt;
                ee_bi <= de_bi;
            end if;
        end process;
    end generate g_dynamic;

    g_static : if not DYNAMIC_BP generate
        pt    <= '0';
        ee_pt <= '0';
    end generate g_static;

    ---------------------------------------------------------------- EX1
    u_rf : entity work.regfile
        port map (
            clk   => clk,
            reset => reset,
            we    => mw_rw,
            wa    => mw_rd,
            wd    => mw_val,
            ra    => de_rs,
            rb    => de_rt,
            qa    => rf_q,
            qb    => rf_q2
        );

    u_fu : entity work.forwarding_unit
        port map (
            rs     => de_rs,
            skip   => x.swap2,
            rd_ex2 => ee_rd,
            rw_ex2 => ee_rw,
            rd_mem => em_rd,
            rw_mem => em_rw,
            fwd    => fwd
        );

    u_fu2 : entity work.forwarding_unit
        port map (
            rs     => de_rt,
            skip   => '0',
            rd_ex2 => ee_rd,
            rw_ex2 => ee_rw,
            rd_mem => em_rd,
            rw_mem => em_rw,
            fwd    => fwd2
        );

    with fwd2 select b_f <=
        ee_res when "01",
        m_val  when "10",
        rf_q2  when others;

    with fwd select a_f <=
        ee_res when "01",
        m_val  when "10",
        rf_q   when others;

    -- Port B reads Rsrc2, the source of every one-register instruction too.
    with x.bsel select b_s <=
        de_imm  when "01",
        in_port when "10",
        b_f     when others;

    u_alu : entity work.alu
        port map (
            a    => a_f,
            sh   => sh_w,
            b    => b_s,
            xsel => x.xsel,
            ysel => x.ysel,
            cin  => x.cin,
            r    => alu_r,
            c    => alu_c0,
            n    => alu_n,
            z    => alu_z
        );

    -- One barrel shifter (left) for SHL and SHR by Imm[4:0] in one cycle: SHR
    -- reverses the bits on the way in, and the ALU reverses them back (xsel 10).
    -- Bit 32 is the last bit shifted out, the C flag of SHL.
    g_arev : for i in 0 to 31 generate
        a_rev(i) <= a_f(31 - i);
    end generate;
    sh_amt <= to_integer(unsigned(de_imm(4 downto 0))) when (x.xsel(1) xor x.xsel(0)) = '1' else 0;
    sh_in  <= '0' & unsigned(a_rev) when x.xsel = "10" else '0' & unsigned(a_f);
    sh_out <= shift_left(sh_in, sh_amt);
    sh_w   <= std_logic_vector(sh_out(31 downto 0));
    alu_c  <= sh_out(32) when x.xsel = "01" else alu_c0;

    ea_mask <= (others => x.ea_a);
    x_lpc   <= x.mem and not x.wr and not x.regwr;

    -- Flags are written at the end of EX1. A jump in EX2 always has its word-2
    -- bubble in EX1, and RTI blocks fetch, so the writers never collide.
    clr <= "000" when taken = '0'    else
           "001" when ee_brc = "00" else
           "010" when ee_brc = "01" else
           "100";

    ccr_next(0) <= mem_q(12) when em_rfl = '1' else
                   '0'       when clr(0) = '1' else
                   alu_z     when x.fl_nz = '1' else
                   ccr(0);
    ccr_next(1) <= mem_q(13) when em_rfl = '1' else
                   '0'       when clr(1) = '1' else
                   alu_n     when x.fl_nz = '1' else
                   ccr(1);
    ccr_next(2) <= mem_q(14) when em_rfl = '1' else
                   '0'       when clr(2) = '1' else
                   '1'       when x.setc = '1' else
                   alu_c     when x.fl_c = '1' else
                   ccr(2);

    ---------------------------------------------------------------- EX2
    -- Rsrc + offset for LDD/STD; for the other users A is masked to 0 and this
    -- is Imm as it is (jump target or the other path's PC, INT vector).
    x12 <= std_logic_vector(unsigned(ee_a12) + unsigned(ee_i12));

    with ee_brc select cond <=
        ccr(0) when "00",
        ccr(1) when "01",
        ccr(2) when others;

    taken  <= ee_jcc and cond;
    flush  <= ee_jcc and (cond xor ee_pt);
    ee_lpc <= ee_mem and not ee_wr and not ee_rw;

    ---------------------------------------------------------------- MEM
    m_val <= mem_q when em_ld = '1' else em_res;
    m_lpc <= em_ld and not em_rw;

    out_port <= out_reg;

    ---------------------------------------------------------------- registers
    process (clk, reset)
    begin
        if reset = '1' then
            boot1    <= '0';
            run      <= '0';
            mem_busy <= '0';
            halted   <= '0';
            intr_d   <= '0';
            pending  <= '0';
            pc       <= (others => '0');
            sp       <= (others => '1');
            ccr      <= "000";
            uc       <= (others => '0');
            out_reg  <= (others => '0');
            fd_valid <= '0';
            de_op    <= OP_NOP;
            ee_mem   <= '0';
            ee_wr    <= '0';
            ee_stk   <= '0';
            ee_rw    <= '0';
            ee_rfl   <= '0';
            ee_jcc   <= '0';
            em_rw    <= '0';
            em_ld    <= '0';
            em_rfl   <= '0';
            mw_rw    <= '0';
        elsif rising_edge(clk) then
            boot1    <= boot0;
            run      <= run or boot1;
            mem_busy <= ee_mem;
            halted   <= halted or (issue and d.is_hlt);
            intr_d   <= intr;
            pending  <= (intr and not intr_d) or (pending and not pend_clr);
            pc       <= pc_next;
            ccr      <= ccr_next;

            if ee_stk = '1' then
                sp <= sp_pm;
            end if;

            if flush = '1' then
                uc <= (others => '0');
            elsif issue = '1' then
                if (d.multi and not last) = '1' then
                    uc <= uc_inc;
                else
                    uc <= (others => '0');
                end if;
            end if;

            if x.out_en = '1' then
                out_reg <= alu_r;
            end if;

            if flush = '1' then
                fd_valid <= '0';
            elsif stall = '0' then
                fd_valid <= valid_in;
            end if;

            if issue = '1' then
                de_op <= d_op;
            else
                de_op <= OP_NOP;
            end if;

            ee_mem <= x.mem;
            ee_wr  <= x.wr;
            ee_stk <= x.stk;
            ee_rw  <= x.regwr;
            ee_rfl <= x.restfl;
            ee_jcc <= x.jcc;

            em_rw  <= ee_rw;
            em_ld  <= ee_mem and not ee_wr;
            em_rfl <= ee_rfl;

            mw_rw  <= em_rw;
        end if;
    end process;

    process (clk)
    begin
        if rising_edge(clk) then
            if stall = '0' then
                fd_ir <= ir_in;
            end if;

            de_ph  <= ph_d;
            de_rd  <= rd_d;
            de_rs  <= rs_d;
            de_rt  <= fd_ir(20 downto 18);
            de_imm <= imm_in;

            ee_res <= alu_r;
            ee_a12 <= a_f(11 downto 0) and ea_mask;
            ee_i12 <= de_imm(11 downto 0);
            ee_rd  <= de_rd;
            ee_brc <= de_op(1 downto 0);

            em_res <= ee_res;
            em_rd  <= ee_rd;

            mw_val <= m_val;
            mw_rd  <= em_rd;
        end if;
    end process;

end architecture rtl;
