`timescale 1ns / 1ps

module energy_accumulator (
    input  wire               clk,
    input  wire               rst,
    input  wire               sample_valid,
    input  wire signed [11:0] sample,
    output reg         [24:0] energy,
    output reg                energy_valid
);

    wire [22:0] sample_squared;
    reg  [24:0] accumulator;
    reg   [1:0] count;

    assign sample_squared = (sample * sample);

    always @(posedge clk) begin
        if (rst) begin
            energy <= 25'b0;
            energy_valid <= 1'b0;
            accumulator <= 25'b0;
            count <= 2'b0;
        end else begin
            energy_valid <= 1'b0;
            if ((count == 2'b11) && sample_valid) begin
                energy <= sample_squared + accumulator;
                energy_valid <= 1'b1;
                count <= 2'b0;
                accumulator <= 25'b0;
            end else if (sample_valid) begin
                accumulator <= accumulator + sample_squared;
                count <= count + 2'b01;
            end
        end
    end

endmodule
