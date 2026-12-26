`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/24/2026 05:47:23 PM
// Design Name: 
// Module Name: rolling_accumulator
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


module rolling_accumulator(
    input clk,
    input rst,
    input frame_valid,
    input [31:0] frame_energy,                                  // e_ incoming
    output reg [34:0] rolling_energy,                           // e_total aswell as e_old. Accumulation.
    output reg energy_valid                                     
    );
    reg [2:0] p;                                                // next write position // pointer
    reg [3:0] count;                                            // number of occupied entries. 
    reg [31:0] buffer [0:7];                                    // previous frame energies 
    
    always @(posedge clk) begin
        if(rst)begin
            p <= 3'b0;
            count <= 4'b0;
            rolling_energy <= 35'b0;
            energy_valid <= 0;
        end else begin
            if(frame_valid) begin
                if (count == 4'd8) begin
                    p <= p + 3'b001;
                    rolling_energy <= rolling_energy + frame_energy - buffer[p];
                    buffer[p] <= frame_energy;
                    energy_valid <= 1'b1;
                end
                else begin
                    count <= count + 4'd1;
                    p <= p + 3'b001;
                    rolling_energy <= rolling_energy + frame_energy;
                    buffer[p] <= frame_energy;
                    energy_valid <= (count == 4'd7);
                end
            end else energy_valid <= 1'b0;
        end
    end
    
    
endmodule
