`timescale 1ns/1ps

module tb_soc;
    reg clk, rstn;
    wire uart_tx;

    string hex_path, ref_path, wave_path;
    integer ref_fd, hex_fd, status, count, max_cycles;
    reg [31:0] expected_id, expected_data, actual_data;
    reg [4:0] expected_rd;

    localparam UART_BIT_NS = 8680;
    reg [7:0] uart_data;
    string uart_expected = {"C boot OK", 8'h0d, 8'h0a};

    initial clk = 0;
    always #5 clk = ~clk;

    soc_top #(
        .CLK_FREQ_HZ(100_000_000),
        .RESET_ADDR(32'h0),
        .BOOT_ROM_SIZE_BYTES(4*1024),
        .SRAM0_SIZE_BYTES(64*1024),
        .UART_BAUD_RATE(115_200)
    ) u_soc_top (
        .clk(clk),
        .rstn(rstn),
        .irq_software(1'b0),
        .irq_external(1'b0),
        .uart_tx(uart_tx)
    );

    // Initialize memory and reset
    initial begin
        rstn = 0;
        count = 0;
        ref_fd = 0;

        if (!$value$plusargs("HEX=%s", hex_path))
            hex_path = "sim/hex/sanity.hex";

        if (!$value$plusargs("REF=%s", ref_path))
            ref_path = "sim/ref/sanity.ref";

        hex_fd = $fopen(hex_path, "r");
        if (!hex_fd)
            $fatal(1, "Cannot open HEX: %s", hex_path);

        $fclose(hex_fd);
        $readmemh(hex_path, u_soc_top.u_boot_rom.memory);

        if ($isunknown(u_soc_top.u_boot_rom.memory[0]))
            $fatal(1, "Boot ROM first word is undefined");

        if (!$test$plusargs("UART_TEST")) begin
            ref_fd = $fopen(ref_path, "r");
            if (!ref_fd)
                $fatal(1, "Cannot open reference: %s", ref_path);
        end

        if ($test$plusargs("UART_TEST")) begin
            for (int i = 0; i < 16384; i++)
                u_soc_top.u_sram0.memory[i] = 32'ha5a5a5a5;
        end

        repeat (10) @(negedge clk);
        rstn = 1;
    end

    // Register writeback
    wire        wb_we   = u_soc_top.u_core.wb_reg_we;
    wire [4:0]  wb_rd   = u_soc_top.u_core.wb_reg_waddr;
    wire [31:0] wb_data = u_soc_top.u_core.wb_reg_wdata;

    // Register checkpoint
    always @(posedge clk) begin
        if (rstn && wb_we) begin
            if ($test$plusargs("TRACE"))
                $display("[WB] x%0d = %08h", wb_rd, wb_data);

            if (wb_rd == 5'd31 && !$test$plusargs("UART_TEST")) begin
                status = $fscanf(ref_fd, "%h %h %h",
                                 expected_id, expected_rd, expected_data);

                if (wb_data === 32'hffffffff) begin
                    if (status != -1 || count == 0)
                        $fatal(1, "Test terminated early or empty reference");

                    $display("TEST PASS: %0d checkpoints", count);
                    $finish;
                end else begin
                    if (status != 3 || $isunknown({expected_id, expected_rd, expected_data}))
                        $fatal(1, "Unexpected checkpoint or malformed reference");

                    if (wb_data !== expected_id)
                        $fatal(1, "Checkpoint ID mismatch: expected=%08h actual=%08h",
                               expected_id, wb_data);

                    if (expected_rd == 0 || expected_rd == 31)
                        $fatal(1, "Reference register must be x1..x30");

                    actual_data = u_soc_top.u_core.u_regfile.reg_files[expected_rd];
                    count = count + 1;

                    if (actual_data !== expected_data) begin
                        $display("[FAIL] Check %0d: x%0d expected=%08h actual=%08h",
                                 expected_id, expected_rd, expected_data, actual_data);
                        $fatal(1, "Register checkpoint mismatch");
                    end

                    $display("[PASS] Check %0d: x%0d = %08h",
                             expected_id, expected_rd, actual_data);
                end
            end
        end
    end

    // UART receiver and checker
    initial begin
        if ($test$plusargs("UART_TEST")) begin
            wait (rstn === 1'b1);

            for (int i = 0; i < uart_expected.len(); i++) begin
                @(negedge uart_tx);

                #(UART_BIT_NS / 2);

                if (uart_tx !== 1'b0)
                    $fatal(1, "UART start bit error");

                for (int j = 0; j < 8; j++) begin
                    #UART_BIT_NS;
                    uart_data[j] = uart_tx;
                end

                #UART_BIT_NS;

                if (uart_tx !== 1'b1)
                    $fatal(1, "UART stop bit error");

                $write("%c", uart_data);

                if (uart_data !== uart_expected[i])
                    $fatal(1, "UART mismatch: expected=%02h actual=%02h",
                           uart_expected[i], uart_data);
            end

            $display("TEST PASS: UART");
            $finish;
        end
    end

    // Timeout
    initial begin
        if (!$value$plusargs("MAX_CYCLES=%d", max_cycles))
            max_cycles = 10000;

        if (max_cycles <= 0)
            $fatal(1, "Invalid MAX_CYCLES");

        wait (rstn === 1'b1);
        repeat (max_cycles) @(negedge clk);
        $fatal(1, "TEST TIMEOUT");
    end

    // Waveform dump
    initial begin
        if ($test$plusargs("DUMP")) begin
`ifdef FSDB
            if (!$value$plusargs("WAVE=%s", wave_path))
                wave_path = "sim/waves/sanity.fsdb";

            $fsdbDumpfile(wave_path);
            $fsdbDumpvars(0, tb_soc);
            $fsdbDumpMDA();
`else
            $fatal(1, "Recompile with FSDB=1 before DUMP=1");
`endif
        end
    end

    final begin
        if (ref_fd != 0)
            $fclose(ref_fd);
    end
endmodule