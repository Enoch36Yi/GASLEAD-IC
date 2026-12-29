`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Create Date: 12/28/2026 03:44:42 PM
// Module Name: sample_validator
// Project Name: GASLEAD-IC-V3
//////////////////////////////////////////////////////////////////////////////////


module sample_validator(
    input clk,
    input rst,
    input signed [15:0] data_in, //ADC
    input word_valid,
    input [31:0] seq_in,
    input overrun,
    output reg signed [15:0] sample_out,
    output reg sample_valid,
    output reg [31:0] seq_out,
    output reg discontinuity
    );

    reg initialized;

    // optimized. consolidated 80 lines of code into this file.
    wire accept = (word_valid && (overrun ||  !initialized || (seq_in != seq_out) ));
    wire gap_detected = overrun || (accept && initialized && (seq_in != seq_out + 1'b1));
    always @(posedge clk) begin
        if(rst) begin
            sample_out <= 16'b0;
            sample_valid <= 1'b0;
            seq_out <= 32'b0;
            discontinuity <= 1'b0;
            initialized <= 1'b0;
        end else begin
            initialized <= word_valid || (initialized && !overrun);
            sample_valid <= accept;
            discontinuity <= gap_detected;
            if(accept) begin
                sample_out <= data_in;
                seq_out <= seq_in;
            end
        end
    end
endmodule
