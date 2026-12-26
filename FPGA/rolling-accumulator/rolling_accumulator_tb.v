`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/25/2026 03:52:07 PM
// Design Name: 
// Module Name: rolling_accumulator_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module rolling_accumulator_tb();
    reg clk_tb, rst_tb, frame_valid_tb;
    reg [31:0] frame_energy_tb;
    wire [34:0] rolling_energy_tb;
    wire energy_valid_tb;
    rolling_accumulator dut(.clk(clk_tb), .rst(rst_tb), .frame_valid(frame_valid_tb),
                            .frame_energy(frame_energy_tb), .rolling_energy(rolling_energy_tb), .energy_valid(energy_valid_tb));
    reg [31:0] ref_buffer [0:7];  
    integer ref_count;
    reg [34:0] ref_energy;
    reg ref_valid;
    integer i;
    integer error_count;
    integer j;
    integer cycle_count, window_count, reset_count;
    integer seed;
    reg [31:0] random_energy;
    reg random_valid, random_reset;
    
    always #5 clk_tb = ~clk_tb;
    initial begin
        clk_tb = 1'b0;
        rst_tb = 1'b1;
        frame_valid_tb = 1'b0;
        frame_energy_tb = 32'b0;
        error_count = 0;
        cycle_count = 0;
        window_count = 0;
        reset_count = 0;
        reference_model(frame_energy_tb, frame_valid_tb, rst_tb);
        @(posedge clk_tb) #1 rst_tb = 1'b0;

        // check_frame(energy, valid, reset)
        // Fill, cross the eighth frame, and wrap the write pointer.
        check_frame(0, 0, 1);
        for (j = 1; j <= 30; j = j + 1)
            check_frame(j, 1'b1, 1'b0);

        // Ignore invalid data, then replace every entry with a genuine zero.
        check_frame(999, 1'b0, 1'b0);
        repeat (8) check_frame(0, 1'b1, 1'b0);

        // Reset halfway through filling.
        check_frame(0, 0, 1);
        repeat (4) check_frame(100, 1, 0);
        check_frame(0, 0, 1);

        // Reset must win over a valid input when the buffer is full.
        repeat (8) check_frame(250, 1, 0);
        check_frame(500, 1, 1);

        // Exercise all 35 bits of the rolling sum.
        repeat (8) check_frame(32'hFFFF_FFFF, 1, 0);
        $display("Directed cycles=%0d errors=%0d", cycle_count, error_count);

        // Separate draws keep their order reproducible with a fixed seed.
        seed = 12345;
        repeat (1000) begin
            random_energy = $random(seed);
            random_valid = $random(seed);
            random_reset = (($random(seed) & 32'hF) == 32'hF);
            check_frame(random_energy, random_valid, random_reset);
        end

        $display("Cycles=%0d windows=%0d resets=%0d errors=%0d",
                 cycle_count, window_count, reset_count, error_count);
        if (error_count == 0) $display("Result: PASS");
        else                  $display("Result: FAIL");
        $finish;
    end

    task reference_model;
        input [31:0] energy_in;
        input valid_in, rst_in;
        if(rst_in) begin
            ref_count = 0;
            ref_energy = 35'b0;
            ref_valid = 1'b0;
            for (i = 0;i < 8; i = i+1) ref_buffer[i] = 32'b0;
        end else if(valid_in)begin
            for(i = 7; i > 0; i = i-1) ref_buffer[i] = ref_buffer[i-1];
            ref_buffer[0] = energy_in;
            if(ref_count < 8 ) ref_count = ref_count + 1;
            ref_energy = 35'b0;
            for (i=0; i < 8; i = i + 1) ref_energy = ref_energy + ref_buffer[i];
            ref_valid = (ref_count == 8);
        end else ref_valid = 1'b0;
    endtask
    
    task check_frame;   //check_frame(frame_energy_tb, frame_valid_tb, rst_tb);
        input [31:0] energy_in;
        input valid_in;
        input rst_in;
        begin
            @(negedge clk_tb)begin
                frame_energy_tb = energy_in;
                frame_valid_tb = valid_in;
                rst_tb = rst_in;
                reference_model(energy_in, valid_in, rst_in);
            end
            @(posedge clk_tb)#1 begin
                cycle_count = cycle_count + 1;
                if (rst_in) reset_count = reset_count + 1;
                if (ref_valid) window_count = window_count + 1;
                if(rolling_energy_tb !== ref_energy)begin
                    error_count = error_count + 1;
                    $display ("Cycle %0d energy expected=%0d actual=%0d", cycle_count, ref_energy, rolling_energy_tb);
                end
                if(energy_valid_tb !== ref_valid)begin
                    error_count = error_count + 1;
                    $display ("Cycle %0d valid expected=%0d actual=%0d", cycle_count, ref_valid, energy_valid_tb);
                end
            end
        end
    endtask
endmodule

