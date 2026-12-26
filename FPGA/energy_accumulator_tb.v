`timescale 1ns / 1ps

module energy_accumulator_tb();
    reg clk_tb, rst_tb, sample_valid_tb;
    reg signed [11:0] sample_tb;
    wire [24:0] energy_tb;
    wire energy_valid_tb;

    energy_accumulator dut(.clk(clk_tb), .rst(rst_tb), .sample_valid(sample_valid_tb),
                           .sample(sample_tb), .energy(energy_tb), .energy_valid(energy_valid_tb));
    always #5 clk_tb = ~clk_tb;
    integer error_count, window_count;
    integer seed;
    reg signed [11:0] tempS;
    reg tempV, tempR;

    initial begin
        error_count = 0;
        window_count = 0;
        clk_tb = 1'b0;
        rst_tb = 1'b1;
        sample_valid_tb = 1'b0;
        sample_tb = 12'b0;
        @(posedge clk_tb) #1;
        reference_model(sample_tb, sample_valid_tb, rst_tb);
        rst_tb = 1'b0;
        // check_sample(sample, valid, rst);
        check_sample(-3, 1, 0);
        check_sample(4, 1, 0);
        check_sample(100, 0, 0);
        check_sample(0, 1, 0);
        check_sample(-2, 1, 0);
        check_sample(10, 0, 0);
        check_sample(3, 1, 0);
        check_sample(4, 1, 0);
        check_sample(-2, 1, 0);
        check_sample(5, 1, 0);

        check_sample(-2048, 1, 0);
        check_sample(-2048, 1, 0);
        check_sample(-2048, 1, 0);
        check_sample(-2048, 1, 0);

        check_sample(0, 1, 0);
        check_sample(0, 1, 0);
        check_sample(0, 1, 0);
        check_sample(0, 1, 0);

        check_sample(3, 1, 0);
        check_sample(4, 1, 0);
        check_sample(7, 1, 1);
        check_sample(2, 1, 0);

        check_sample(3, 1, 0);
        check_sample(-4, 1, 0);
        check_sample(5, 1, 1);
        check_sample(-6, 1, 0);

        check_sample(0, 0, 1);
        check_sample(2047, 1, 0);
        check_sample(2047, 1, 0);
        check_sample(2047, 1, 0);
        check_sample(2047, 1, 0);
        check_sample(0, 0, 1);

        // Five directed windows, followed by 1,000 randomized windows.
        seed = 12345;
        while (window_count < 1005) begin
            tempS = $random(seed);
            tempV = $random(seed);
            tempR = ( ($random(seed) & 4'b1111) == 4'b1111);
            check_sample(tempS, tempV, tempR);
        end

        $display("%s", (error_count == 0) ? "Result: PASS" : "Result: FAIL");
        $display("Windows tested: %0d", window_count);
        $display("Errors detected: %0d", error_count);

        $finish;
    end

    integer ref_count;
    reg [24:0] ref_acc, ref_energy;
    reg ref_valid;
    integer ref_sq;

    task check_sample;
        input signed [11:0] sample_in;
        input valid_in;
        input rst_in;
        @(negedge clk_tb) begin
            sample_tb = sample_in;
            sample_valid_tb = valid_in;
            rst_tb = rst_in;
            reference_model(sample_in, valid_in, rst_in);
            if (ref_valid) window_count = window_count + 1;
            @(posedge clk_tb) #1 begin
                if (dut.accumulator !== ref_acc) begin
                    error_count = error_count + 1;
                    $display("FAIL accumulator: expected %0d, got %0d", ref_acc, dut.accumulator);
                end
                if (energy_tb !== ref_energy) begin
                    error_count = error_count + 1;
                    $display("FAIL energy: expected %0d, got %0d", ref_energy, dut.energy);
                end
                if (energy_valid_tb !== ref_valid) begin
                    error_count = error_count + 1;
                    $display("FAIL energy_valid: expected %0d, got %0d", ref_valid, energy_valid_tb);
                end
            end
        end
    endtask

    task reference_model;
        input signed [11:0] ref_sample;
        input valid_in, ref_rst;
        begin
            if (ref_rst) begin
                ref_count = 0;
                ref_acc = 25'b0;
                ref_energy = 25'b0;
                ref_valid = 1'b0;
            end else begin
                ref_valid = 1'b0;
                if (valid_in) begin
                    ref_sq = ref_sample * ref_sample;
                    ref_acc = ref_acc + ref_sq;
                    ref_count = ref_count + 1;
                    if (ref_count == 4) begin
                        ref_valid = 1'b1;
                        ref_count = 0;
                        ref_energy = ref_acc;
                        ref_acc = 25'b0;
                    end
                end
            end
        end
    endtask
endmodule
