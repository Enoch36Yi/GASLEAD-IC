`timescale 1ns / 1ps

module leak_detector_fsm#(
    //actual threholds come from real GASLEAD recordings
    parameter [34:0] HIGH_THRESHOLD = 1000,
    parameter [34:0] LOW_THRESHOLD = 700
    )(
    input clk,
    input rst,
    input energy_valid,
    input [34:0] rolling_energy,
    output leak_detected
    );
    localparam BASELINE = 2'd0;   //no leak
    localparam SUSPECTED = 2'd1;  //first high measurement
    localparam LEAK = 2'd2;       //leak confirmed
    localparam RECOVERY = 2'd3;   //baseline measurement after leak confirmation
    reg [1:0] state;
    assign leak_detected = (state == LEAK || state == RECOVERY);
    always @(posedge clk) begin
        if(rst) state <= BASELINE;
        else if (energy_valid)begin
            case(state)
                BASELINE: if (rolling_energy >= HIGH_THRESHOLD) state <= SUSPECTED ;
                SUSPECTED: state <= (rolling_energy >= HIGH_THRESHOLD) ? LEAK : BASELINE;
                LEAK: if (rolling_energy <= LOW_THRESHOLD) state <= RECOVERY; 
                RECOVERY: state <= (rolling_energy <= LOW_THRESHOLD) ? BASELINE : LEAK;
                default: state <= BASELINE;
            endcase
        end   
    end
    
    
endmodule
