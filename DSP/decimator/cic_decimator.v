`timescale 1ns / 1ps


module cic_decimator(
    input clk,
    input rst,
    input signed [15:0] sample_in,
    input sample_valid,
    input [31:0] seq_in,
    input discontinuity,
    output reg signed [19:0] sample_out,
    output reg sample_valid_out,
    output reg [31:0] seq_out,
    output reg discontinuity_out
    );
    reg[1:0] state, stage_count ;
    reg [4:0] decimation_count;
    reg signed [34:0] integrator [3:0];
    reg signed [34:0] comb_delay [2:0];
    reg [31:0] id;
    reg signed [34:0] mediate;
    reg signed [34:0] operand_b;
    reg subtract;
    wire signed [34:0] result;
    integer i;
    localparam IDLE = 2'b0;
    localparam INTEGRATE = 2'b1;
    localparam COMB = 2'b10;
    reg [3:0] warm_up_count;
    
    assign result = (subtract) ? (mediate - operand_b) : (mediate + operand_b);
    
    always @(posedge clk)begin
        if(rst)begin
            state <= IDLE;
            stage_count <= 2'b0;
            decimation_count <= 5'b0;
            id <= 32'b0;
            mediate <= 35'b0;
            sample_out <= 20'b0;
            sample_valid_out <= 1'b0;
            seq_out <= 32'b0;
            discontinuity_out <= 1'b0;
            warm_up_count <= 4'b0;
            for(i = 0; i < 4; i = i + 1) begin
                integrator[i] <= 35'b0;
                if(i < 3) comb_delay[i] <= 35'b0;
            end
        end else if(discontinuity)begin
                state <= IDLE;
                stage_count <= 2'b0;
                decimation_count <= 5'b0;
                warm_up_count <= 4'b0;
                id <= 32'b0;
                mediate <= 35'b0;
                sample_out <= 20'b0;
                sample_valid_out <= 1'b0;
                seq_out <= 32'b0;
                for(i = 0; i < 4; i = i + 1) begin
                    integrator[i] <= 35'b0;
                    if(i < 3) comb_delay[i] <= 35'b0;
                end
                sample_valid_out <= 1'b0;
                discontinuity_out <= 1'b1;
                if(sample_valid)begin
                    mediate <= sample_in;
                    id <= seq_in;        
                    stage_count <= 2'b0; 
                    state <= INTEGRATE;  
                end
        end else begin
            sample_valid_out <= 1'b0;
            discontinuity_out <= 1'b0;
            case (state)
                IDLE:       if(sample_valid)begin
                                mediate <= sample_in;
                                id <= seq_in;
                                stage_count <= 2'b0;
                                state <= INTEGRATE;
                            end
                INTEGRATE:  begin mediate <= result;
                                    for(i=0; i<3; i=i+1)integrator[i] <= integrator[i+1];
                                if(stage_count < 3) begin
                                    stage_count <= stage_count + 2'b01;
                                    integrator[3] <= result;
                                end else begin
                                    stage_count <= 2'b0;
                                    decimation_count <= (decimation_count == 5'd24) ? 5'd0 : (decimation_count + 5'd1);
                                    if(decimation_count == 5'd23)begin
                                        integrator[3] <= 35'b0;
                                        state <= COMB;
                                    end else begin
                                            integrator[3] <=  result;
                                            state <= IDLE;
                                    end
                                end
                            end
                COMB: begin
                          if(stage_count < 3) begin
                            mediate <= result;
                            comb_delay[2] <= mediate;
                            for(i=0; i<2; i=i+1) comb_delay[i] <= comb_delay[i+1];
                            stage_count <= stage_count + 2'b01;
                          end else begin
                            stage_count <= 2'd0;
                            state <= IDLE;
                            if(warm_up_count < 9) warm_up_count <= warm_up_count + 4'd1;
                            else begin
                                sample_out <= result[34:15];
                                seq_out <= id;
                                sample_valid_out <= 1'b1;
                            end
                          end
                      end
            endcase
        end
    end
    always @(*)begin
        operand_b = 35'b0;
        subtract = 1'b0;
        case(state)                  
        INTEGRATE: begin
            operand_b = integrator[0];
            subtract = 1'b0;
        end
        COMB: begin
            if(stage_count < 3)begin
                operand_b = comb_delay[0];
                subtract = 1'b1;
            end else operand_b = mediate[34] ? 35'sd16383 : 35'sd16384;
        end
        endcase
    end

endmodule
