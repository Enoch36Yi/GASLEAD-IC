`timescale 1ns / 1ps

module frame_accumulator_tb();
    reg clk_tb, rst_tb, energy_valid_tb;
    reg [24:0] energy_tb;
    wire [31:0] frame_energy_tb;
    wire frame_valid_tb;
    
    frame_accumulator #(.FRAME_SIZE(4)) dut(.clk(clk_tb), .rst(rst_tb),
                 .energy_valid(energy_valid_tb), .energy(energy_tb), 
                 .frame_energy(frame_energy_tb), .frame_valid(frame_valid_tb) );
    //reference_model registers
    reg [31:0] ref_acc;
    reg [31:0] ref_energy;
    reg ref_valid;
    //check_energy registers
    integer error_ch;
    integer seed;
    reg [24:0] random_nrg;
    reg random_valid, random_rst;
    integer i;
    
    
    always #5 clk_tb = ~clk_tb;
    initial begin
        error_ch = 0;
        clk_tb = 1'b0;
        rst_tb = 1'b1;
        energy_valid_tb = 1'b0;
        energy_tb = 25'b0;
        reference_model(energy_tb, energy_valid_tb, rst_tb);
        @(posedge clk_tb) #1 rst_tb <= 1'b0;
        //test case 1
        repeat(4) check_energy(10,1,0); 
        //case 2
        repeat(2) check_energy(11,1,0);
        check_energy(11,0,0);
        repeat(2)check_energy(11,1,0);
        //case 3
        repeat(8) check_energy(12,1,0); 
        //case 4
        repeat(4) check_energy(25'h1FFFFFF,1,0);
        //case 5
        repeat(4) check_energy(0,1,0);
        //case 6
        repeat(2) check_energy(17,1,0);
        check_energy(17,0,1);
        repeat(4) check_energy(17,1,0);
        //case 7
        repeat(3) check_energy(21,1,0);
        check_energy(21,1,1);
        //case 8
        repeat(4) check_energy(36,1,0);
        check_energy(36,0,0);
        //randomized testing 
        seed = 12345;
        i = 0;
        while(i < 1000)begin
            random_nrg = $random(seed);
            random_valid = $random(seed);
            check_energy(random_nrg, random_valid, 0);
            if(ref_valid) i = i + 1;
        end
        $display ("===== SIMULATION RESULTS ===== \n Frame Size: %0d \n Random Frames: %0d \n", dut.FRAME_SIZE, i);
        $display("Errors: %0d \n Results: %0s \n ==============================", error_ch, (error_ch ? "FAIL" : "PASS")  ) ;
        $finish;
    end
   
    task reference_model; //reference_model(energy_tb, energy_valid_tb, rst_tb);
        input [24:0] energy_in;
        input valid_in;
        input rst_in;
        integer ref_count;
        begin
            if(rst_in) begin
                ref_count = 0;
                ref_acc = 32'b0;
                ref_energy = 32'b0;
                ref_valid = 1'b0;
            end else begin
                if(valid_in && ref_count < (dut.FRAME_SIZE - 1) )begin
                    ref_acc = ref_acc + energy_in;
                    ref_count = ref_count + 1;
                    ref_valid = 1'b0;
                end else if (valid_in && ref_count == (dut.FRAME_SIZE - 1) )begin
                    ref_energy = ref_acc + energy_in;
                    ref_acc = 32'b0;
                    ref_count = 0;
                    ref_valid = 1'b1;
                end
                else ref_valid = 1'b0;
            end
        end
    endtask
   
    task check_energy; //check_energy(energy_tb, energy_valid_tb, rst_tb);
        input [24:0] energy_ch;
        input valid_ch;
        input rst_ch;
        begin
            @(negedge clk_tb)begin
                energy_tb = energy_ch;
                energy_valid_tb = valid_ch;
                rst_tb = rst_ch;
            end
            reference_model(energy_ch, valid_ch, rst_ch);
            @(posedge clk_tb) #1 begin
                if(ref_energy !== frame_energy_tb) begin
                    $display ("ERROR. Expected: %0d. Actual: %0d.", ref_energy, frame_energy_tb);
                    error_ch = error_ch + 1;
                end if(ref_valid !== frame_valid_tb)begin 
                    $display ("ERROR. Expected: %0d. Actual: %0d.", ref_valid, frame_valid_tb);
                    error_ch = error_ch + 1;
                end
            end
        end
    endtask
endmodule
