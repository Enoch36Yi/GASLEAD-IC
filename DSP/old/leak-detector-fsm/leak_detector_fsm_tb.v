`timescale 1ns / 1ps

module leak_detector_fsm_tb();
    reg clk_tb, rst_tb, energy_valid_tb;
    reg [34:0] rolling_energy_tb;
    wire leak_detected_tb;
    
    leak_detector_fsm dut(.clk(clk_tb), .rst(rst_tb),
                    .energy_valid(energy_valid_tb), .rolling_energy(rolling_energy_tb), .leak_detected(leak_detected_tb) );
    
    localparam integer RANDOM_SEED = 12345;
    localparam integer RANDOM_CYCLES = 10000;
    integer seed, valid_count, reset_count;
    reg [34:0] random_nrg;
    reg random_valid, random_rst;
    integer errorQ, check_count;
    //for reference_model
    reg ref_detected;
    integer high_count, low_count;
    
    always #5 clk_tb = ~clk_tb;
    initial begin
        errorQ = 0;
        check_count = 0;
        clk_tb = 1'b0;
        rst_tb = 1'b1;
        energy_valid_tb = 1'b0;
        rolling_energy_tb = 35'b0;
        reference_model(rolling_energy_tb, energy_valid_tb, rst_tb);
        @(posedge clk_tb) #1 rst_tb = 1'b0;
        
        repeat(8)check_leak(11,1,0);    //case 1
        check_leak(1000000,1,0);        //case 2
        check_leak(850,1,0);            //break the streak after one spike.
        repeat(2)check_leak(1200,1,0);  //case 3
        repeat(2)check_leak(1200,1,0);  //case 4
        check_leak(850,1,0);
        check_leak(346,1,0);            //case 5
        check_leak(1200,1,0);
        repeat(2)check_leak(346,1,0);   //case 6
        check_leak(1500,1,0);           //case 7
        check_leak(1500,0,0);
        check_leak(1500,1,0);
        check_leak(1500,0,1);                 //case 8
        check_leak(dut.LOW_THRESHOLD, 1, 0);  //case 9
        repeat(2) check_leak(dut.HIGH_THRESHOLD, 1, 0);
        repeat(2) check_leak(dut.LOW_THRESHOLD, 1, 0);

        seed = RANDOM_SEED;
        valid_count = 0;
        reset_count = 0;
        repeat (RANDOM_CYCLES) begin
            random_nrg = {$random(seed)} % 32'd2001;
            random_valid = ($random(seed) & 32'd1) != 0;
            random_rst = ($random(seed) & 32'd31) == 0;
            check_leak(random_nrg, random_valid, random_rst);
            if (random_valid) valid_count = valid_count + 1;
            if (random_rst) reset_count = reset_count + 1;
        end

        $display("===== LEAK DETECTOR FSM =====");
        $display("Directed checks: %0d", check_count - RANDOM_CYCLES);
        $display("Random cycles: %0d  Seed: %0d", RANDOM_CYCLES, RANDOM_SEED);
        $display("Random valid pulses: %0d  Resets: %0d", valid_count, reset_count);
        $display("Total checks: %0d  Errors: %0d", check_count, errorQ);
        $display("Result: %s", (errorQ == 0) ? "PASS" : "FAIL");
        $finish;
    end
    
    task check_leak; //check_leak(rolling_energy_tb, energy_valid_tb, rst_tb);
        input [34:0] energy_ch;
        input valid_ch;
        input rst_ch;
        begin
            @(negedge clk_tb)begin
                rolling_energy_tb = energy_ch;
                energy_valid_tb = valid_ch;
                rst_tb = rst_ch;
                reference_model(energy_ch, valid_ch, rst_ch);
            end
            @(posedge clk_tb) #1 begin
                check_count = check_count + 1;
                if (leak_detected_tb !== ref_detected) begin
                    errorQ = errorQ + 1;
                    $display("ERROR check=%0d energy=%0d valid=%b rst=%b expected=%b actual=%b",
                             check_count, energy_ch, valid_ch, rst_ch, ref_detected, leak_detected_tb);
                end
            end
        end
    endtask
    
    task reference_model; //reference_model(rolling_energy_tb, energy_valid_tb, rst_tb);
        input [34:0] ref_nrg;
        input ref_valid;
        input ref_rst;
        begin
            if(ref_rst) begin
                ref_detected = 1'b0;
                high_count = 0;
                low_count = 0;
                
            end else if (ref_valid) begin
                if (ref_detected)begin //in the instant of a leak
                    if(ref_nrg <= dut.LOW_THRESHOLD) begin
                        low_count = low_count + 1;
                        if (low_count == 2)begin
                            ref_detected = 1'b0;
                            low_count = 0;
                        end
                    end
                    else low_count = 0;
                    
                end else if(ref_nrg >= dut.HIGH_THRESHOLD) begin
                    high_count = high_count + 1;
                    if (high_count == 2)begin
                        ref_detected = 1'b1;
                        high_count = 0;
                    end
                end else high_count = 0;
            end
        end
    endtask
endmodule
