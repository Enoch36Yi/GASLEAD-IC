`timescale 1ns / 1ps

module sample_validator_tb();
    reg clk_tb, rst_tb, word_valid_tb, overrun_tb;
    reg signed [15:0] data_in_tb;
    reg [31:0] seq_in_tb;

    wire signed [15:0] sample_out_tb;
    wire sample_valid_tb, discontinuity_tb;
    wire [31:0] seq_out_tb;

    sample_validator dut(
        .clk(clk_tb), .rst(rst_tb), .data_in(data_in_tb),
        .word_valid(word_valid_tb), .seq_in(seq_in_tb), .overrun(overrun_tb),
        .sample_out(sample_out_tb), .sample_valid(sample_valid_tb),
        .seq_out(seq_out_tb), .discontinuity(discontinuity_tb)
    );

    reg signed [15:0] ref_data_out;
    reg [31:0] ref_seq_out;
    reg ref_sample_valid, ref_discontinuity, ref_initialized;
    integer errors, checks, directed_checks;

    localparam integer RANDOM_CYCLES = 10000, RANDOM_SEED = 12345;
    reg signed [15:0] adc_ran;
    reg [31:0] seq_ran;
    reg [2:0] selector;
    reg valid_ran, overrun_ran, rst_ran;
    integer seed;
    integer consec_count, dup_count, skip_count, arb_count;
    integer accepted_count, rejected_count, gap_count, overrun_count, reset_count;

    always #5 clk_tb = ~clk_tb;
    initial begin
        clk_tb = 0; rst_tb = 1;
        word_valid_tb = 0; overrun_tb = 0;
        data_in_tb = 0; seq_in_tb = 0;
        errors = 0; checks = 0;
        reference_model;
        @(posedge clk_tb) #1 rst_tb = 0;

        run_directed_tests;
        directed_checks = checks;
        if (directed_checks !== 47) report_mismatch("directed count", 47, directed_checks);

        // Count generated patterns and their outcomes separately during random testing.
        seed = RANDOM_SEED;
        consec_count = 0; dup_count = 0; skip_count = 0; arb_count = 0;
        accepted_count = 0; rejected_count = 0;
        gap_count = 0; overrun_count = 0; reset_count = 0;
        repeat (RANDOM_CYCLES) begin
            adc_ran = $random(seed);
            valid_ran = ($random(seed) & 2'b11) != 0;
            overrun_ran = ($random(seed) & 5'd31) == 0;
            rst_ran = ($random(seed) & 7'd127) == 0;
            selector = $random(seed) & 3'd7;
            case (selector)
                3'd0:    begin seq_ran = ref_seq_out;         dup_count = dup_count + 1;       end
                3'd1:    begin seq_ran = ref_seq_out + 32'd2; skip_count = skip_count + 1;     end
                3'd2:    begin seq_ran = $random(seed);       arb_count = arb_count + 1;       end
                default: begin seq_ran = ref_seq_out + 32'd1; consec_count = consec_count + 1; end
            endcase
            check_sample(adc_ran, seq_ran, valid_ran, overrun_ran, rst_ran);
            if (rst_tb) reset_count = reset_count + 1;
            else begin
                if (ref_sample_valid) accepted_count = accepted_count + 1;
                else if (word_valid_tb) rejected_count = rejected_count + 1;
                if (overrun_tb) overrun_count = overrun_count + 1;
                else if (ref_discontinuity) gap_count = gap_count + 1;
            end
        end

        if (checks - directed_checks !== RANDOM_CYCLES)
            report_mismatch("random count", RANDOM_CYCLES, checks - directed_checks);
        if (consec_count + dup_count + skip_count + arb_count !== RANDOM_CYCLES)
            report_mismatch("stimulus count", RANDOM_CYCLES,
                            consec_count + dup_count + skip_count + arb_count);
        $display("Directed checks: %0d  Random checks: %0d  Seed: %0d",
                 directed_checks, checks - directed_checks, RANDOM_SEED);
        $display("Stimulus: consecutive=%0d duplicate=%0d skip=%0d arbitrary=%0d",
                 consec_count, dup_count, skip_count, arb_count);
        $display("Outcomes: accepted=%0d rejected=%0d gaps=%0d overruns=%0d resets=%0d",
                 accepted_count, rejected_count, gap_count, overrun_count, reset_count);
        $display("Total checks: %0d  Errors: %0d  Result: %s", checks, errors,
                 (errors === 0) ? "PASS" : "FAIL");
        $finish;
    end

    // check_sample(data, sequence, word_valid, overrun, reset)
    task run_directed_tests;
        begin
            check_sample( 99, 77, 0, 0, 0);                    // D01 Idle, then ID zero
            check_sample(-12,  0, 1, 0, 0);
            check_sample(  0,  0, 0, 0, 1);                    // D02 Start at arbitrary ID
            check_sample(125, 40, 1, 0, 0);
            check_sample(125, 41, 1, 0, 0);                    // D03 Same data, new ID
            check_sample(250, 41, 1, 0, 0);                    // D04 New data, same ID
            check_sample(  -7, 42, 1, 0, 0);                   // D05 Repeated retries
            check_sample( 200, 42, 1, 0, 0);
            check_sample(-200, 42, 1, 0, 0);
            check_sample(   0, 42, 1, 0, 0);

            repeat (3) check_sample(16'hxxxx, 32'hxxxxxxxx, 0, 0, 0); // D06 Idle with X inputs
            check_sample(31, 43, 1, 0, 0);
            check_sample(32, 45, 1, 0, 0);                     // D07 Skip one ID
            check_sample(33, 46, 1, 0, 0);
            check_sample(-7, 32'h8000_002f, 1, 0, 0);          // D08 Gap in bit 31
            check_sample( 8, 32'h8000_0030, 1, 0, 0);
            check_sample( 9, 32'h8000_0033, 1, 0, 0);          // D09 Consecutive gaps
            check_sample(10, 32'h8000_0038, 1, 0, 0);
            check_sample(11, 32'h8000_0039, 0, 0, 0);
            check_sample(        0, 32'h8000_0039, 1, 0, 0);   // D10 Valid zero
            check_sample(16'sh8000, 32'h8000_003a, 1, 0, 0);   // D11 Signed limits
            check_sample(16'sh7fff, 32'h8000_003b, 1, 0, 0);

            check_sample( 0, 0,             0, 0, 1);          // D12 Wrap, then retry
            check_sample(12, 32'hffff_fffe, 1, 0, 0);
            check_sample(13, 32'hffff_ffff, 1, 0, 0);
            check_sample(14, 0,             1, 0, 0);
            check_sample(15, 0,             1, 0, 0);
            check_sample( 0, 0,             0, 0, 1);          // D13 Gap across wrap
            check_sample(16, 32'hffff_fffe, 1, 0, 0);
            check_sample(17, 0,             1, 0, 0);

            check_sample(18, 1, 0, 1, 0);                      // D14 Overrun without word
            check_sample(19, 2, 0, 0, 0);
            check_sample(20, 0, 1, 0, 0);
            check_sample(21, 1, 1, 1, 0);                      // D15 Overrun with next ID
            check_sample(22, 2, 1, 0, 0);
            check_sample(-23, 2, 1, 1, 0);                     // D16 Overrun with duplicate ID
            check_sample( 24, 2, 1, 0, 0);

            check_sample(25,  3, 1, 0, 0);                     // D17 Reset midstream
            check_sample(26,  4, 1, 0, 1);
            check_sample(27, 90, 1, 0, 0);
            check_sample(-28, 91, 1, 1, 1);                    // D18 Reset wins over overrun
            check_sample( 29,  0, 1, 0, 0);
            check_sample(30, 5, 1, 0, 0);                      // D19 Gap, retry, resume
            check_sample(31, 5, 1, 0, 0);
            check_sample(32, 6, 1, 0, 0);
        end
    endtask

    task reference_model;
        reg [31:0] delta;
        begin
            if (rst_tb) begin
                ref_data_out = 16'b0;
                ref_seq_out = 32'b0;
                ref_sample_valid = 1'b0;
                ref_discontinuity = 1'b0;
                ref_initialized = 1'b0;
            end else begin
                ref_sample_valid = 1'b0;
                ref_discontinuity = overrun_tb;
                if (overrun_tb) ref_initialized = 1'b0;
                if (ref_initialized) delta = seq_in_tb - ref_seq_out;
                if (word_valid_tb && (!ref_initialized || delta != 0)) begin
                    ref_data_out = data_in_tb;
                    ref_seq_out = seq_in_tb;
                    ref_sample_valid = 1'b1;
                    ref_discontinuity = overrun_tb || (ref_initialized && (delta > 1));
                    ref_initialized = 1'b1;
                end
            end
        end
    endtask

    task report_mismatch;
        input [8*16-1:0] signal_name;
        // Keep signed samples negative and allow the full unsigned sequence range.
        input signed [32:0] expected, actual;
        begin
            errors = errors + 1;
            $display("ERROR at %0t: %0s expected %0d, got %0d",
                     $time, signal_name, expected, actual);
        end
    endtask

    task check_sample;
        input signed [15:0] data_ch;
        input [31:0] seq_ch;
        input valid_ch, overrun_ch, rst_ch;
        begin
            @(negedge clk_tb);
            data_in_tb = data_ch;
            seq_in_tb = seq_ch;
            word_valid_tb = valid_ch;
            overrun_tb = overrun_ch;
            rst_tb = rst_ch;
            reference_model;
            @(posedge clk_tb) #1;
            checks = checks + 1;
            if (sample_out_tb !== ref_data_out)         report_mismatch("sample_out", ref_data_out, sample_out_tb);
            if (seq_out_tb !== ref_seq_out)             report_mismatch("seq_out", ref_seq_out, seq_out_tb);
            if (sample_valid_tb !== ref_sample_valid)   report_mismatch("sample_valid", ref_sample_valid, sample_valid_tb);
            if (discontinuity_tb !== ref_discontinuity) report_mismatch("discontinuity", ref_discontinuity, discontinuity_tb);
        end
    endtask

endmodule
