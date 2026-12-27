`timescale 1ns / 1ps

module frame_accumulator#(
    parameter FRAME_SIZE = 125
    )(
    input wire clk,
    input wire rst,
    input wire energy_valid,
    input wire [24:0] energy,
    output reg [31:0] frame_energy,
    output reg frame_valid
    );
    
    reg [6:0] count;
    reg [31:0] finNrg;
    
    always @(posedge clk) begin
        if(rst)begin
            frame_energy <= 32'b0;
            frame_valid <= 1'b0;
            count <= 7'b0;
            finNrg <= 32'b0;
        end else begin
            if (count == FRAME_SIZE - 1 && energy_valid)begin //right after 
                frame_energy <= finNrg + energy;
                frame_valid <= 1'b1;
                finNrg <= 32'b0;
                count <= 7'd0;
            end else if (energy_valid)begin
                finNrg <= finNrg + energy;
                frame_valid <= 1'b0;
                count <= count + 7'd1;
            end else begin
                frame_valid <= 1'b0;
            end
        end
    end
endmodule
