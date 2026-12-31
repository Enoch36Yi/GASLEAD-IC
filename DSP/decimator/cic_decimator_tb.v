`timescale 1ns / 1ps

// Run to $finish. Checks only the CIC interface, so the internal schedule can change
// as long as each selected conversion still produces its result eight clocks later.
module cic_decimator_tb;
    reg clk_tb, rst_tb, sample_valid_tb, discontinuity_tb;
    reg signed [15:0] sample_in_tb;
    reg [31:0] seq_in_tb;
    wire signed [19:0] sample_out_tb;
    wire [31:0] seq_out_tb;
    wire sample_valid_out_tb, discontinuity_out_tb;

    cic_decimator dut(
        .clk(clk_tb), .rst(rst_tb),
        .sample_in(sample_in_tb), .sample_valid(sample_valid_tb),
        .seq_in(seq_in_tb), .discontinuity(discontinuity_tb),
        .sample_out(sample_out_tb), .sample_valid_out(sample_valid_out_tb),
        .seq_out(seq_out_tb), .discontinuity_out(discontinuity_out_tb)
    );

    localparam integer RATE = 25, TAPS = 97, FIRST = 248, LATENCY = 8;
    localparam integer SEED = 12345;
    integer taps [0:TAPS-1];
    reg signed [15:0] history [0:TAPS-1];
    reg signed [19:0] expected_sample;
    reg [31:0] next_id, expected_id;
    reg expected_valid, expected_gap, passed;
    integer cycle, index_in_stream, due, errors, outputs, cancellations, gaps;
    integer seed, n, phase, kind, offset, spacing;
    reg signed [15:0] random_sample;

    always #5 clk_tb = ~clk_tb;

    // Convolve four length-25 boxcars once. Descend so each pass reads old taps.
    task build_kernel;
        integer pass, k, j, gain;
        begin
            taps[0] = 1;
            for (k = 1; k < TAPS; k = k + 1) taps[k] = 0;
            for (pass = 1; pass <= 4; pass = pass + 1)
                for (k = pass * (RATE-1); k > 0; k = k - 1)
                    for (j = 1; j < RATE && j <= k; j = j + 1)
                        taps[k] = taps[k] + taps[k-j];

            gain = 0;
            for (k = 0; k < TAPS; k = k + 1) gain = gain + taps[k];
            if (gain != 390625) $fatal(1, "Incorrect reference kernel gain %0d", gain);
        end
    endtask

    // A direct dot product avoids duplicating the RTL's integrators and combs.
    task reference_model;
        integer k;
        reg signed [63:0] raw, rounded;
        begin
            expected_gap = discontinuity_tb && !rst_tb;
            if (rst_tb || discontinuity_tb) begin
                if (due >= cycle) cancellations = cancellations + 1;
                due = -1;
                index_in_stream = 0;
                expected_sample = 0;
                expected_id = 0;
            end
            // A simultaneous gap and valid sample starts a new stream at index 0.
            if (sample_valid_tb && !rst_tb) begin
                history[index_in_stream % TAPS] = sample_in_tb;
                // By the first published sample all 97 history entries are fresh.
                if (index_in_stream >= FIRST && index_in_stream % RATE == 23) begin
                    raw = 0;
                    for (k = 0; k < TAPS; k = k + 1)
                        raw = raw + taps[k] * $signed(history[(index_in_stream-k) % TAPS]);
                    // Round the magnitude to nearest, then restore the sign.
                    rounded = ((raw < 0 ? -raw : raw) + 64'sd16384) / 64'sd32768;
                    expected_sample = raw < 0 ? -rounded : rounded;
                    expected_id = seq_in_tb;
                    due = cycle + LATENCY;
                end
                index_in_stream = index_in_stream + 1;
            end
            expected_valid = (cycle == due);
        end
    endtask

    // Drive on the falling edge and sample one ns after the DUT's rising edge.
    task tick;
        input signed [15:0] value;
        input valid, gap, reset;
        begin
            @(negedge clk_tb);
            sample_in_tb = value;
            sample_valid_tb = valid;
            seq_in_tb = valid ? next_id : 32'hxxxx_xxxx;
            discontinuity_tb = gap;
            rst_tb = reset;
            if (valid && !reset) next_id = next_id + 32'd1;
            reference_model;

            @(posedge clk_tb) #1;
            if (sample_valid_out_tb !== expected_valid ||
                discontinuity_out_tb !== expected_gap ||
                ((expected_valid || reset) &&
                 (sample_out_tb !== expected_sample || seq_out_tb !== expected_id))) begin
                errors = errors + 1;
                if (errors <= 8) begin
                    $display("Mismatch at cycle %0d, accepted %0d, reset %b", cycle, index_in_stream, reset);
                    $display("  expected valid=%b gap=%b sample=%0d id=%h",
                             expected_valid, expected_gap, expected_sample, expected_id);
                    $display("  observed valid=%b gap=%b sample=%0d id=%h",
                             sample_valid_out_tb, discontinuity_out_tb, sample_out_tb, seq_out_tb);
                end
            end
            if (sample_valid_out_tb === 1'b1) outputs = outputs + 1;
            if (discontinuity_out_tb === 1'b1) gaps = gaps + 1;
            cycle = cycle + 1;
        end
    endtask

    task send_sample;
        input signed [15:0] value;
        input integer clocks;
        begin
            tick(value, 1, 0, 0);
            repeat (clocks-1) tick(16'hxxxx, 0, 0, 0);
        end
    endtask

    task check_dc;
        input signed [15:0] level;
        input signed [19:0] answer;
        begin
            tick(0, 0, 1, 0);
            next_id = 32'hffff_ff07; // First output ID is ffffffff, next is 00000018.
            repeat (324) send_sample(level, 50);
            if (expected_sample !== answer) $fatal(1, "DC reference failed for %0d", level);
        end
    endtask

    task check_rounding;
        input signed [15:0] impulse;
        input signed [19:0] answer;
        begin
            tick(0, 0, 1, 0);
            repeat (FIRST) send_sample(0, 10);
            send_sample(impulse, 10); // Tap zero is one, so raw equals impulse.
            if (expected_sample !== answer) $fatal(1, "Rounding reference failed for %0d", impulse);
        end
    endtask

    initial begin
        clk_tb = 0; rst_tb = 1; sample_valid_tb = 0; discontinuity_tb = 0;
        sample_in_tb = 0; seq_in_tb = 0; next_id = 0;
        cycle = 0; due = -1; outputs = 0; errors = 0; cancellations = 0; gaps = 0;
        passed = 0;
        seed = SEED;
        build_kernel;
        tick(-99, 1, 1, 1); // Reset has priority over both other controls.

        check_dc(16'sh8000, -390625);
        check_dc(16'sh7fff,  390613);
        check_dc(-1, -12);
        check_dc( 0,   0);
        check_dc( 1,  12);
        check_rounding( 16383,  0);
        check_rounding( 16384,  1);
        check_rounding( 16385,  1);
        check_rounding(-16383,  0);
        check_rounding(-16384, -1);
        check_rounding(-16385, -1);

        // Sweep all decimation phases and follow each impulse until it ages out.
        for (phase = 0; phase < RATE; phase = phase + 1) begin
            tick(0, 0, 1, 0);
            for (n = 0; n <= 348; n = n + 1)
                send_sample(n == 224 + phase ? 16'sh8000 : 16'sd0, 10);
        end

        // Interrupt integration, comb, rounding (+8) and idle (+9, +10).
        // Test reset, a gap alone and a gap with a replacement sample.
        for (kind = 0; kind < 3; kind = kind + 1)
            for (offset = 1; offset <= 10; offset = offset + 1) begin
                tick(0, 0, 1, 0);
                repeat (FIRST) send_sample(1234, 10);
                send_sample(30000, offset);
                next_id = 1000;
                tick(16'sh8000, kind != 1, 1, kind == 0);
                repeat (9) tick(16'hxxxx, 0, 0, 0);
                for (n = 0; n < 275; n = n + 1) send_sample(1100 + n, 10);
            end

        tick(0, 0, 1, 0);
        for (n = 0; n < 1024; n = n + 1)
            send_sample(n[0] ? 16'sh8000 : 16'sh7fff, 50);

        // Stress the shortest safe spacing (9 clocks) and longer idle intervals.
        tick(0, 0, 1, 0);
        repeat (10000) begin
            random_sample = $random(seed);
            spacing = 9 + ($random(seed) & 63);
            send_sample(random_sample, spacing);
        end
        repeat (LATENCY + 1) tick(16'hxxxx, 0, 0, 0);

        // Expected results by section: 20 + 6 + 125 + 66 + 32 + 391.
        $display("CIC seed=%0d clocks=%0d outputs=%0d gaps=%0d cancelled=%0d errors=%0d",
                 SEED, cycle, outputs, gaps, cancellations, errors);
        if (errors != 0 || outputs != 640 || gaps != 88 || cancellations != 24)
            $fatal(1, "CIC FAIL");
        passed = 1;
        $display("CIC PASS");
        $finish;
    end
endmodule
